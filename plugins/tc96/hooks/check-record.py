#!/usr/bin/env python3
"""Runs a check and records its result, or reuses the record of the same check on the same code.

Enforces TEST-11. Usage:
  check-record.py [--fresh] [--timeout <seconds>] -- <command...> [:: <command...>]
  check-record.py state
  check-record.py delivery open <slug> | close | deferring
  check-record.py measures [--all]

Commands joined by `::` run in order as one check and stop at the first failure.
A record is reused only when it is a pass, the state of the code is the same and it holds the
same command in the same folder. The state is the git tree of every tracked and untracked file
that is not ignored, uncommitted ones included, without docs/runs/ (the run log of a delivery).
Ignored files (node_modules, .env.local) and anything outside the repository are not in it.
Records live in the git directory of the worktree, so they are never committed.

One check runs at a time on the machine, whatever the repository or the session. A check that
finds another one running waits for it, up to TC96_CHECK_WAIT seconds, then ends with 75 and
does not run. It then waits up to a minute for free memory: the peak of its last run, or
TC96_CHECK_FREE_MB. With a systemd user session it runs under a memory limit, what is free less
a reserve for the desktop (TC96_CHECK_MEMORY_MB sets it, 0 turns it off), and ends with 137 past it.
--timeout counts the run, not the wait, and ends with 124. Every end stops the whole process tree.
"""
import contextlib
import datetime
import fcntl
import hashlib
import json
import os
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time

RUN_LOG = "docs/runs"
DELIVERY_TTL_HOURS = float(os.environ.get("TC96_CHECK_DELIVERY_TTL", "24"))
LOCK = os.environ.get("TC96_CHECK_LOCK") or os.path.expanduser("~/.cache/tc96/check.lock")
LOCK_WAIT = float(os.environ.get("TC96_CHECK_WAIT", "600"))
MEMORY_WAIT = 60
FREE_MB = int(os.environ.get("TC96_CHECK_FREE_MB", "4096"))
RESERVE_MB = 1024
HELD = "TC96_CHECK_HELD"
BUSY, TIMED_OUT, OUT_OF_MEMORY = 75, 124, 137
COUNT_LINE = re.compile(
    r"^\s*\d+ (pass|fail|skip|todo|passed|failed|flaky|skipped|expect\(\) calls)\b"
    r"|Ran \d+ tests? across|^\s*\d+ scenarios?\b|^\s*\d+ steps?\b|^\s*Tasks:"
)
ANSI = re.compile(r"\x1b\[[0-9;]*m")


def git(args, cwd, env=None):
    out = subprocess.run(["git"] + args, cwd=cwd, env=env, capture_output=True, text=True)
    return out.stdout.strip() if out.returncode == 0 else None


def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def age_hours(stamp):
    then = datetime.datetime.strptime(stamp, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=datetime.timezone.utc)
    return (datetime.datetime.now(datetime.timezone.utc) - then).total_seconds() / 3600


class Repo:
    def __init__(self):
        self.root = git(["rev-parse", "--show-toplevel"], os.getcwd())
        self.dir = None
        if self.root:
            git_dir = git(["rev-parse", "--absolute-git-dir"], self.root)
            self.dir = os.path.join(git_dir, "tc96-checks")
            os.makedirs(self.dir, exist_ok=True)

    def state(self):
        """The tree hash of the working files, or None when it cannot be computed."""
        index = git(["rev-parse", "--git-path", "index"], self.root)
        index = os.path.join(self.root, index)
        fd, tmp = tempfile.mkstemp(dir=self.dir, prefix="index-")
        os.close(fd)
        try:
            if os.path.exists(index):
                shutil.copyfile(index, tmp)
            else:
                os.unlink(tmp)
            env = dict(os.environ, GIT_INDEX_FILE=tmp)
            if git(["add", "-A", "--", "."], self.root, env) is None:
                return None
            git(["rm", "-r", "-q", "--cached", "--ignore-unmatch", "--", RUN_LOG], self.root, env)
            return git(["write-tree"], self.root, env)
        finally:
            for leftover in (tmp, tmp + ".lock"):
                if os.path.exists(leftover):
                    os.unlink(leftover)

    def path(self, name):
        return os.path.join(self.dir, name)

    def event(self, kind, record):
        line = {k: record.get(k) for k in ("command", "cwd", "state", "exit", "seconds")}
        line.update(at=now(), ts=time.time(), kind=kind)
        with open(self.path("events.jsonl"), "a") as f:
            f.write(json.dumps(line) + "\n")
        delivery = self.delivery()
        if delivery:
            delivery["touched"] = now()
            self.write_delivery(delivery)

    def delivery(self):
        try:
            with open(self.path("delivery.json")) as f:
                return json.load(f)
        except (OSError, ValueError):
            return None

    def write_delivery(self, delivery):
        fd, tmp = tempfile.mkstemp(dir=self.dir, prefix="delivery-")
        with os.fdopen(fd, "w") as f:
            json.dump(delivery, f)
        os.replace(tmp, self.path("delivery.json"))


def counts_of(output):
    lines = [ANSI.sub("", line).strip() for line in output.splitlines()]
    return [line for line in lines if COUNT_LINE.search(line)][-8:]


class Stopped(Exception):
    pass


def free_mb():
    try:
        with open("/proc/meminfo") as f:
            return next(int(line.split()[1]) // 1024 for line in f if line.startswith("MemAvailable:"))
    except (OSError, StopIteration):
        return None


@contextlib.contextmanager
def machine(shown):
    """Holds the machine for one check. Yields the seconds waited, or None when it stayed busy."""
    if os.environ.get(HELD):
        yield 0
        return
    os.makedirs(os.path.dirname(LOCK), exist_ok=True)
    started = time.time()
    with open(LOCK, "a+") as lock:
        told = False
        while True:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                lock.seek(0)
                holder = lock.read().strip() or "another check"
                if time.time() - started >= LOCK_WAIT:
                    print(f"check-record: `{shown}` did not run: after {LOCK_WAIT:g} s this machine still runs {holder}. "
                          "This is not a failed check: run the same command again when that one ends.")
                    yield None
                    return
                if not told:
                    print(f"check-record: waiting for {holder}", flush=True)
                    told = True
                time.sleep(0.2)
        lock.truncate(0)
        lock.write(f"`{shown}` in {os.getcwd()} (pid {os.getpid()}, since {now()})")
        lock.flush()
        try:
            yield time.time() - started if told else 0
        finally:
            lock.truncate(0)


def wait_for_memory(wanted):
    started = time.time()
    free = free_mb()
    while free is not None and free < wanted and time.time() - started < min(MEMORY_WAIT, LOCK_WAIT):
        time.sleep(0.5)
        free = free_mb()
    if free is not None and free < wanted:
        print(f"check-record: {free} MB free, {wanted} MB wanted; running anyway", flush=True)


SCOPE = ["systemd-run", "--user", "--scope", "-q", "--expand-environment=no", "-p", "MemorySwapMax=0", "-p", "OOMPolicy=stop"]


def memory_limit():
    """The limit of the run in MB, or None when it runs without one."""
    if os.environ.get(HELD) or not shutil.which("systemd-run"):
        return None
    free = free_mb()
    chosen = os.environ.get("TC96_CHECK_MEMORY_MB")
    limit = int(chosen) if chosen else max(RESERVE_MB, (free or 0) - RESERVE_MB)
    if not limit or free is None:
        return None
    probe = subprocess.run(SCOPE + ["--collect", "-p", f"MemoryMax={limit}M", "--", "true"], capture_output=True)
    return limit if probe.returncode == 0 else None


class Run:
    """One command of a check, with every process it starts."""

    def __init__(self, command, limit, number):
        self.unit = f"tc96-check-{os.getpid()}-{number}.scope" if limit else None
        self.peak_mb = None
        if self.unit:
            command = SCOPE + [f"--unit={self.unit}", "-p", f"MemoryMax={limit}M", "--"] + command
        self.process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                                        errors="replace", env=dict(os.environ, **{HELD: "1"}))
        if self.unit:
            threading.Thread(target=self.sample, daemon=True).start()

    def sample(self):
        while self.process.returncode is None:
            try:
                with open(f"/proc/{self.process.pid}/cgroup") as f:
                    group = f.read().strip().split("::", 1)[1]
                if group.endswith(self.unit):
                    with open(f"/sys/fs/cgroup{group}/memory.stat") as f:
                        used = next(int(line.split()[1]) for line in f if line.startswith("anon "))
                    self.peak_mb = max(self.peak_mb or 0, used // 1024 // 1024)
            except (OSError, IndexError, StopIteration):
                pass
            time.sleep(0.25)

    def stop(self):
        children = {}
        listed = subprocess.run(["ps", "-A", "-o", "pid=,ppid="], capture_output=True, text=True).stdout
        for line in listed.splitlines():
            pid, parent = map(int, line.split())
            children.setdefault(parent, []).append(pid)
        tree = [self.process.pid]
        for pid in tree:
            tree += children.get(pid, [])
        if self.unit:
            subprocess.run(["systemctl", "--user", "kill", "--signal=KILL", self.unit], capture_output=True)
        for pid in tree:
            with contextlib.suppress(ProcessLookupError, PermissionError):
                os.kill(pid, signal.SIGKILL)

    def ran_out_of_memory(self):
        if not self.unit:
            return False
        show = ["systemctl", "--user", "show", "-p", "ActiveState", "-p", "Result", self.unit]
        for _ in range(20):
            unit = subprocess.run(show, capture_output=True, text=True).stdout
            if "ActiveState=active" not in unit and "ActiveState=deactivating" not in unit:
                break
            time.sleep(0.1)
        if "Result=oom-kill" not in unit:
            return False
        subprocess.run(["systemctl", "--user", "reset-failed", self.unit], capture_output=True)
        return True


def execute(command, timeout, limit, log):
    """Runs the commands in order. Returns the exit code and the peak of memory in MB."""
    timed_out = threading.Event()
    runs = []

    def expire():
        timed_out.set()
        for run in runs:
            if run.process.returncode is None:
                run.stop()

    timer = threading.Timer(timeout, expire) if timeout else None
    if timer:
        timer.daemon = True
        timer.start()
    exit_code = 0
    try:
        for number, part in enumerate(command):
            run = Run(part, limit, number)
            runs.append(run)
            if timed_out.is_set():
                run.stop()
            for line in run.process.stdout:
                sys.stdout.write(line)
                if log:
                    log.write(line)
            exit_code = run.process.wait()
            if timed_out.is_set():
                exit_code = TIMED_OUT
            elif run.ran_out_of_memory():
                exit_code = OUT_OF_MEMORY
                print(f"check-record: stopped at the memory limit of {limit} MB, which keeps the machine alive. "
                      "Run fewer files at a time, or free memory and run it again.")
            if exit_code:
                break
    except (KeyboardInterrupt, Stopped):
        for run in runs:
            if run.process.poll() is None:
                run.stop()
        raise
    finally:
        if timer:
            timer.cancel()
    return exit_code, max((run.peak_mb or 0 for run in runs), default=0) or None


def reuse(repo, record_path, shown, cwd, state):
    if not state or not os.path.exists(record_path):
        return False
    with open(record_path) as f:
        record = json.load(f)
    if record.get("exit") != 0 or record.get("state") != state or not record.get("stable"):
        return False
    repo.event("reused", record)
    print(f"check-record: reused the pass of `{shown}` in {cwd} from {record['at']} "
          f"({record['seconds']} s), same code state {state[:12]}")
    for line in record.get("counts", []):
        print(f"  {line}")
    print(f"  output: {record['output']}")
    return True


def last_peak(record_path):
    try:
        with open(record_path) as f:
            return json.load(f).get("peak_mb")
    except (OSError, ValueError):
        return None


def run_check(repo, command, fresh, timeout):
    shown = " && ".join(shlex.join(part) for part in command)
    if not repo.root:
        print("check-record: not in a git repository, the result is not recorded", file=sys.stderr)
        with machine(shown) as waited:
            if waited is None:
                return BUSY
            wait_for_memory(FREE_MB)
            return execute(command, timeout, memory_limit(), None)[0]
    cwd = os.path.relpath(os.getcwd(), repo.root)
    key = hashlib.sha256(f"{cwd}\0{shown}".encode()).hexdigest()[:24]
    before = repo.state()
    record_path = repo.path(f"{key}.json")
    if not fresh and reuse(repo, record_path, shown, cwd, before):
        return 0
    with machine(shown) as waited:
        if waited is None:
            return BUSY
        if waited:
            before = repo.state()
            if not fresh and reuse(repo, record_path, shown, cwd, before):
                return 0
        peak = last_peak(record_path)
        wait_for_memory(peak + RESERVE_MB if peak else FREE_MB)
        limit = memory_limit()
        output_path = repo.path(f"{key}.log")
        started = time.time()
        with open(output_path, "w") as log:
            exit_code, peak = execute(command, timeout, limit, log)
        seconds = round(time.time() - started, 1)
        after = repo.state()
    with open(output_path, errors="replace") as log:
        counts = counts_of(log.read())
    record = {
        "version": 1, "command": shown, "cwd": cwd, "scope": f"{cwd}: {shown}",
        "state": after, "stable": bool(before) and before == after,
        "head": git(["rev-parse", "HEAD"], repo.root), "exit": exit_code, "at": now(),
        "seconds": seconds, "waited": round(waited, 1), "peak_mb": peak, "limit_mb": limit,
        "counts": counts, "output": output_path,
    }
    with open(record_path, "w") as f:
        json.dump(record, f, indent=1)
    repo.event("ran", record)
    note = "" if record["stable"] else "; the code changed while the command ran, so this record is never reused"
    ended = f", stopped at the limit of {timeout} s" if exit_code == TIMED_OUT and timeout else ""
    memory = f", peak {peak} MB" if peak else ""
    print(f"check-record: ran `{shown}` in {cwd}: exit {exit_code}{ended}, {seconds} s{memory}, "
          f"code state {(after or 'unknown')[:12]}{note}")
    print(f"  record: {record_path}")
    return exit_code


def delivery_command(repo, args):
    if not repo.root:
        return 1
    action = args[0] if args else ""
    branch = git(["rev-parse", "--abbrev-ref", "HEAD"], repo.root)
    if action == "open" and len(args) == 2:
        repo.write_delivery({"slug": args[1], "branch": branch, "opened": now(), "opened_ts": time.time(), "touched": now()})
        print(f"check-record: delivery {args[1]} open on {branch}")
        return 0
    if action == "close":
        delivery = repo.delivery()
        if delivery:
            measures(repo, False)
            os.unlink(repo.path("delivery.json"))
        return 0
    if action == "deferring":
        delivery = repo.delivery()
        if not delivery:
            return 1
        reason = None
        if delivery.get("branch") != branch:
            reason = f"it was opened on {delivery.get('branch')}"
        elif not os.path.isdir(os.path.join(repo.root, RUN_LOG, delivery["slug"])):
            reason = "its run folder is not in this tree"
        elif age_hours(delivery.get("touched", delivery["opened"])) > DELIVERY_TTL_HOURS:
            reason = f"no check ran in it for {DELIVERY_TTL_HOURS:g} h"
        else:
            upstream = git(["rev-parse", "-q", "--verify", "@{upstream}"], repo.root)
            if upstream and upstream == git(["rev-parse", "HEAD"], repo.root):
                reason = "its last commit is pushed"
        if reason:
            print(f"delivery {delivery['slug']} does not defer the checks: {reason}")
            return 1
        print(f"delivery {delivery['slug']} in progress")
        return 0
    print(__doc__, file=sys.stderr)
    return 2


def measures(repo, everything):
    if not repo.root:
        return 1
    delivery = None if everything else repo.delivery()
    since = delivery["opened_ts"] if delivery else 0
    events = []
    try:
        with open(repo.path("events.jsonl")) as f:
            events = [json.loads(line) for line in f if line.strip()]
    except OSError:
        pass
    events = [e for e in events if e["ts"] >= since]
    ran = [e for e in events if e["kind"] == "ran"]
    reused = [e for e in events if e["kind"] == "reused"]
    print("| Measure | Value |")
    print("|---|---|")
    if delivery:
        print(f"| Delivery | {delivery['slug']}, opened {delivery['opened']} |")
        print(f"| Elapsed | {round(age_hours(delivery['opened']) * 60)} min |")
    print(f"| Check runs | {len(ran)} ran, {len(reused)} reused |")
    print(f"| Check time | {round(sum(e['seconds'] for e in ran))} s ran, "
          f"{round(sum(e['seconds'] for e in reused))} s not run again |")
    print(f"| Failed runs | {len([e for e in ran if e['exit'] != 0])} |")
    print()
    print("| Command | Folder | Ran | Reused | Seconds ran | Last exit |")
    print("|---|---|---|---|---|---|")
    rows = {}
    for e in events:
        row = rows.setdefault((e["command"], e["cwd"]), {"ran": 0, "reused": 0, "seconds": 0.0, "exit": None})
        row[e["kind"]] += 1
        if e["kind"] == "ran":
            row["seconds"] += e["seconds"]
            row["exit"] = e["exit"]
    for (command, cwd), row in rows.items():
        last = "—" if row["exit"] is None else row["exit"]
        print(f"| `{command}` | {cwd} | {row['ran']} | {row['reused']} | {round(row['seconds'])} | {last} |")
    return 0


def main(argv):
    if "--" in argv:
        split = argv.index("--")
        options, command = argv[:split], argv[split + 1:]
        fresh, timeout = "--fresh" in options, None
        if "--timeout" in options:
            timeout = float(options[options.index("--timeout") + 1])
        parts = [[]]
        for token in command:
            if token == "::":
                parts.append([])
            else:
                parts[-1].append(token)
        if not all(parts):
            print(__doc__, file=sys.stderr)
            return 2

        def stopped(signum, _frame):
            raise Stopped(signum)

        for signum in (signal.SIGTERM, signal.SIGHUP):
            signal.signal(signum, stopped)
        try:
            return run_check(Repo(), parts, fresh, timeout)
        except Stopped as error:
            return 128 + error.args[0]
    if argv[:1] == ["state"]:
        repo = Repo()
        state = repo.state() if repo.root else None
        print(state or "unknown")
        return 0 if state else 1
    if argv[:1] == ["delivery"]:
        return delivery_command(Repo(), argv[1:])
    if argv[:1] == ["measures"]:
        return measures(Repo(), "--all" in argv)
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

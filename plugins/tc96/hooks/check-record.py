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
"""
import datetime
import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
import threading
import time

RUN_LOG = "docs/runs"
DELIVERY_TTL_HOURS = float(os.environ.get("TC96_CHECK_DELIVERY_TTL", "24"))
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


def run_check(repo, command, fresh, timeout):
    shown = " && ".join(shlex.join(part) for part in command)
    if not repo.root:
        print("check-record: not in a git repository, the result is not recorded", file=sys.stderr)
        for part in command:
            exit_code = subprocess.run(part).returncode
            if exit_code:
                return exit_code
        return 0
    cwd = os.path.relpath(os.getcwd(), repo.root)
    key = hashlib.sha256(f"{cwd}\0{shown}".encode()).hexdigest()[:24]
    before = repo.state()
    record_path = repo.path(f"{key}.json")
    if not fresh and before and os.path.exists(record_path):
        with open(record_path) as f:
            record = json.load(f)
        if record.get("exit") == 0 and record.get("state") == before and record.get("stable"):
            repo.event("reused", record)
            print(f"check-record: reused the pass of `{shown}` in {cwd} from {record['at']} "
                  f"({record['seconds']} s), same code state {before[:12]}")
            for line in record.get("counts", []):
                print(f"  {line}")
            print(f"  output: {record['output']}")
            return 0

    output_path = repo.path(f"{key}.log")
    started = time.time()
    timed_out = []
    running = []
    timer = None
    if timeout:
        timer = threading.Timer(timeout, lambda: (timed_out.append(True), [p.kill() for p in running]))
        timer.start()
    exit_code = 0
    try:
        with open(output_path, "w") as log:
            for part in command:
                process = subprocess.Popen(part, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
                running.append(process)
                for line in process.stdout:
                    sys.stdout.write(line)
                    log.write(line)
                exit_code = process.wait()
                if exit_code or timed_out:
                    break
    except KeyboardInterrupt:
        for process in running:
            process.kill()
        raise
    finally:
        if timer:
            timer.cancel()
    if timed_out:
        exit_code = 124
    seconds = round(time.time() - started, 1)
    after = repo.state()
    with open(output_path, errors="replace") as log:
        counts = counts_of(log.read())
    record = {
        "version": 1, "command": shown, "cwd": cwd, "scope": f"{cwd}: {shown}",
        "state": after, "stable": bool(before) and before == after,
        "head": git(["rev-parse", "HEAD"], repo.root), "exit": exit_code, "at": now(),
        "seconds": seconds, "counts": counts, "output": output_path,
    }
    with open(record_path, "w") as f:
        json.dump(record, f, indent=1)
    repo.event("ran", record)
    note = "" if record["stable"] else "; the code changed while the command ran, so this record is never reused"
    limit = f", stopped at the limit of {timeout} s" if exit_code == 124 else ""
    print(f"check-record: ran `{shown}` in {cwd}: exit {exit_code}{limit}, {seconds} s, "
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
        return run_check(Repo(), parts, fresh, timeout)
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

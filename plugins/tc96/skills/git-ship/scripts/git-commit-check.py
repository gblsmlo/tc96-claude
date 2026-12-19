#!/usr/bin/env python3
"""PreToolUse hook (Bash, if: "Bash(git *commit*)"): check a commit before it is created.

1. Secrets. Scans the lines the commit would add: the staged diff, plus what the same
   command stages first (`git add <paths> && git commit ...`, `git commit -a`,
   `git commit <paths>`), untracked files included. It also flags private key and .env
   files by name. A hit denies the command, with file:line and a masked value. A line
   that carries `gitleaks:allow` or `pragma: allowlist secret` is skipped.
2. Message. Runs the conventional-commit skill's check_message.py on the -m / -F /
   heredoc message. ERROR denies, WARN goes back as context. It is skipped when the
   repository has its own commitlint config or its recent log does not follow
   Conventional Commits (CC-10: the repository's convention wins), and when the
   message cannot be read (editor, --amend or --no-edit, $(...) other than a heredoc).
3. Attribution. A Co-Authored-By or "Generated with Claude" line in the message denies
   the command, whatever the repository's convention.

Declared with onFailure: "block". If the secret scan itself fails, the commit is
blocked rather than let through unscanned. A failure in the message check never blocks.
Silent (exit 0, no output) when there is nothing to report.
Debug: GIT_COMMIT_CHECK_LOG=/path appends one line per run.
"""
import ast
import json
import os
import re
import shlex
import subprocess
import sys
import time
from pathlib import Path

MAX_LINES = 200_000
MAX_FILE_BYTES = 5_000_000
ALLOW_MARKERS = ("gitleaks:allow", "pragma: allowlist secret")

PATTERNS = [
    ("private key", re.compile(r"-----BEGIN (?:RSA |EC |DSA |OPENSSH |PGP |ENCRYPTED )?PRIVATE KEY(?: BLOCK)?-----")),
    ("AWS access key id", re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b")),
    ("GitHub token", re.compile(r"\bgh[pousr]_[A-Za-z0-9]{36,}\b|\bgithub_pat_[A-Za-z0-9_]{60,}")),
    ("GitLab token", re.compile(r"\bglpat-[A-Za-z0-9_-]{20,}")),
    ("Slack token", re.compile(r"\bxox[abprs]-[A-Za-z0-9-]{10,}")),
    ("Slack webhook", re.compile(r"https://hooks\.slack\.com/services/T[A-Za-z0-9]+/B[A-Za-z0-9]+/[A-Za-z0-9]+")),
    ("Google API key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
    ("Stripe live key", re.compile(r"\b(?:sk|rk)_live_[0-9A-Za-z]{24,}")),
    ("Anthropic API key", re.compile(r"\bsk-ant-[A-Za-z0-9_-]{20,}")),
    ("OpenAI API key", re.compile(r"\bsk-(?:proj|svcacct|admin)-[A-Za-z0-9_-]{20,}|\bsk-[A-Za-z0-9]{48}\b")),
    ("npm token", re.compile(r"\bnpm_[A-Za-z0-9]{36}\b")),
]
ASSIGNMENT = re.compile(
    r"(?i)\b(password|passwd|pwd|secret|client[_-]?secret|api[_-]?key|access[_-]?token|auth[_-]?token|private[_-]?key)"
    r"[\"']?\s*[:=]\s*[\"']([^\"'\s]{12,})[\"']"
)
DB_URL = re.compile(r"\b(?:postgres(?:ql)?|mysql|mariadb|mongodb(?:\+srv)?|redis|rediss|amqps?)://([^:/\s@]+):([^@/\s]{4,})@([^/:\s]+)")
PLACEHOLDER = re.compile(r"(?i)example|sample|changeme|change-me|placeholder|dummy|fake|test|xxx|\*\*\*|<|\$\{|\{\{|process\.env|import\.meta|your[_-]")
LOCAL_HOSTS = {"localhost", "127.0.0.1", "0.0.0.0", "host.docker.internal", "db", "postgres", "mysql", "redis", "mongo"}
SENSITIVE_NAME = re.compile(r"(^|/)(\.env(\.[^/]*)?|id_(rsa|dsa|ecdsa|ed25519)|[^/]*\.(pem|key|p12|pfx|jks|keystore)|credentials\.json|service-account[^/]*\.json)$")
SAFE_ENV_SUFFIX = re.compile(r"\.env\.(example|sample|template|dist|defaults)$")

HEADER_RE = re.compile(r"^[a-z]+(\([^()]*\))?!?: \S")
COMMITLINT = ("commitlint.config.js", "commitlint.config.cjs", "commitlint.config.mjs", "commitlint.config.ts",
              ".commitlintrc", ".commitlintrc.json", ".commitlintrc.yaml", ".commitlintrc.yml", ".commitlintrc.js", ".commitlintrc.cjs")


# home/CLAUDE.md: no Co-Authored-By or other attribution line in commits.
ATTRIBUTION_RE = re.compile(r"^\s*(Co-Authored-By:|.*Generated with \[?Claude)", re.IGNORECASE)


def log(msg):
    path = os.environ.get("GIT_COMMIT_CHECK_LOG")
    if path:
        with open(path, "a") as f:
            f.write(f"{time.strftime('%H:%M:%S')}\t{msg}\n")


def git(args, cwd, check=True):
    r = subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, errors="replace")
    if check and r.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)}: {r.stderr.strip()}")
    return r.stdout


# ---------- parse the shell command ----------------------------------------------------
def extract_heredocs(cmd):
    """Replace heredoc bodies with placeholders; return the new command and the bodies."""
    bodies = []
    pat = re.compile(r"(<<-?)\s*(['\"]?)(?P<tag>\w+)\2[^\n]*\n(?P<body>.*?)\n[ \t]*(?P=tag)\b", re.S)

    def repl(m):
        bodies.append(m.group("body"))
        return f"{m.group(1)} __HEREDOC{len(bodies) - 1}__"

    return pat.sub(repl, cmd), bodies


SEPARATORS = set(";&|()\n")


def segments(cmd):
    cmd = cmd.replace("\\\n", " ")  # line continuation
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=";&|()\n")
    lex.whitespace = " \t\r"  # a newline outside quotes separates commands, as in the shell
    lex.whitespace_split = True
    lex.commenters = ""
    seg = []
    for tok in lex:
        if tok and set(tok) <= SEPARATORS:
            if seg:
                yield seg
            seg = []
        else:
            seg.append(tok)
    if seg:
        yield seg


def git_invocations(cmd, cwd):
    """Yield (subcommand, args, workdir) for each git call in the command.

    A `cd`/`pushd` earlier in the same command moves the working directory for the
    calls after it, as the shell would.
    """
    for seg in segments(cmd):
        i = 0
        while i < len(seg) and re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", seg[i]):
            i += 1
        if i < len(seg) and seg[i] in ("cd", "pushd"):
            dest = next((a for a in seg[i + 1:] if not a.startswith("-")), "~")
            cwd = os.path.join(cwd, os.path.expanduser(os.path.expandvars(dest)))
            continue
        if i >= len(seg) or os.path.basename(seg[i]) != "git":
            continue
        i += 1
        wd = cwd
        while i < len(seg) and seg[i].startswith("-"):
            if seg[i] == "-C" and i + 1 < len(seg):
                wd = os.path.join(wd, os.path.expanduser(os.path.expandvars(seg[i + 1]))); i += 2
            elif seg[i] == "-c" and i + 1 < len(seg):
                i += 2
            else:
                i += 1
        if i < len(seg):
            yield seg[i], seg[i + 1:], wd


def parse_commit(args, bodies):
    o = {"messages": [], "file": None, "all": False, "paths": [], "amend": False, "no_edit": False, "reuse": False, "unreadable": False}
    i = 0
    while i < len(args):
        a = args[i]
        nxt = args[i + 1] if i + 1 < len(args) else None
        if a == "--":
            o["paths"] += args[i + 1:]; break
        if a in ("-m", "--message") and nxt is not None:
            o["messages"].append(nxt); i += 2; continue
        if a.startswith("--message="):
            o["messages"].append(a.split("=", 1)[1]); i += 1; continue
        if a.startswith("-m") and len(a) > 2 and not a.startswith("--"):
            o["messages"].append(a[2:]); i += 1; continue
        if a in ("-F", "--file") and nxt is not None:
            o["file"] = nxt; i += 2; continue
        if a.startswith("--file="):
            o["file"] = a.split("=", 1)[1]; i += 1; continue
        if a in ("-a", "--all"):
            o["all"] = True
        elif a == "--amend":
            o["amend"] = True
        elif a == "--no-edit":
            o["no_edit"] = True
        elif a in ("-C", "-c", "--reuse-message", "--reedit-message", "--fixup", "--squash") or a.startswith(("--fixup=", "--squash=", "--reuse-message=", "--reedit-message=")):
            o["reuse"] = True
            if a in ("-C", "-c", "--reuse-message", "--reedit-message", "--fixup", "--squash"):
                i += 1
        elif re.match(r"^-[a-zA-Z]{2,}$", a):  # combined short flags: -am "msg", -aF file, -av
            flags = a[1:]
            if "a" in flags:
                o["all"] = True
            if flags[-1] in "mF" and nxt is not None:
                o["messages" if flags[-1] == "m" else "file"] = (o["messages"] + [nxt]) if flags[-1] == "m" else nxt
                i += 2
                continue
        elif not a.startswith("-"):
            o["paths"].append(a)
        i += 1
    resolved = []
    for m in o["messages"]:
        h = re.search(r"__HEREDOC(\d+)__", m)
        if h:
            resolved.append(bodies[int(h.group(1))])
        elif "$(" in m or "`" in m:
            o["unreadable"] = True
        else:
            resolved.append(m)
    o["messages"] = resolved
    return o


# ---------- collect added lines --------------------------------------------------------
def header_path(raw):
    """Path from a `+++ ` diff header (prefixes forced to a/ b/; quoted when git escapes it)."""
    raw = raw.rstrip("\t")
    if raw.startswith('"') and raw.endswith('"'):
        try:
            raw = ast.literal_eval("b" + raw).decode("utf-8", "replace")
        except (ValueError, SyntaxError):
            raw = raw.strip('"')
    if raw == "/dev/null":
        return None
    return raw[2:] if raw.startswith("b/") else raw


def diff_lines(text):
    out, f, n = [], None, 0
    for ln in text.splitlines():
        if ln.startswith("+++ "):
            f = header_path(ln[4:])
        elif ln.startswith("@@"):
            m = re.search(r"\+(\d+)", ln)
            n = int(m.group(1)) if m else 0
        elif ln.startswith("+") and f:
            out.append((f, n, ln[1:])); n += 1
        elif not ln.startswith("-") and f:
            n += 1
    return out


def untracked_lines(wd, paths, skipped):
    out = []
    names = [n for n in git(["ls-files", "-z", "--others", "--exclude-standard", "--", *paths], wd).split("\0") if n]
    for name in names:
        p = Path(wd, name)
        try:
            if p.stat().st_size > MAX_FILE_BYTES:
                skipped.append(f"{name} (over {MAX_FILE_BYTES // 1_000_000} MB)")
                continue
            data = p.read_bytes()
        except OSError:
            continue
        if b"\0" in data[:8000]:
            continue
        for i, ln in enumerate(data.decode("utf-8", "replace").splitlines(), 1):
            out.append((name, i, ln))
    return out, names


# Fixed a/ b/ prefixes and unquoted paths, whatever diff.noprefix, diff.mnemonicPrefix,
# core.quotePath or an external diff driver say.
DIFF = ["-c", "core.quotePath=false", "diff", "-U0", "--no-color", "--no-ext-diff", "--no-textconv",
        "--src-prefix=a/", "--dst-prefix=b/"]
NAMES = ["diff", "--name-only", "-z", "--diff-filter=ACMR"]


def names_of(out):
    return {n for n in out.split("\0") if n}


def collect(wd, add_paths, add_all, add_update, commit):
    """Lines the commit would add, the files it would touch, and what was not scanned."""
    skipped = []
    lines = diff_lines(git([*DIFF, "--cached"], wd))
    files = names_of(git([*NAMES, "--cached"], wd))
    worktree_paths = list(add_paths) + list(commit["paths"])
    if add_all or add_update or commit["all"]:  # tracked changes not staged yet
        lines += diff_lines(git(DIFF, wd))
        files |= names_of(git(NAMES, wd))
    if add_all:  # -A stages the whole repository, whatever the current folder
        u, names = untracked_lines(wd, [":/"], skipped)
        lines += u; files |= set(names)
    if worktree_paths:
        lines += diff_lines(git([*DIFF, "--", *worktree_paths], wd))
        files |= names_of(git([*NAMES, "--", *worktree_paths], wd))
        u, names = untracked_lines(wd, worktree_paths, skipped)
        lines += u; files |= set(names)
    if len(lines) > MAX_LINES:
        skipped.append(f"{len(lines) - MAX_LINES} added lines after the first {MAX_LINES}")
        lines = lines[:MAX_LINES]
    return lines, files, skipped


def mask(s):
    return s[:4] + "…" if len(s) > 4 else "…"


def scan(lines, files):
    hits = []
    for f in sorted(files):
        if SENSITIVE_NAME.search(f) and not SAFE_ENV_SUFFIX.search(f):
            hits.append(f"{f}: file that usually holds secrets (.env, private key, credentials)")
    seen = set()
    for f, n, text in lines:
        if any(m in text for m in ALLOW_MARKERS):
            continue
        for name, rx in PATTERNS:
            m = rx.search(text)
            if m:
                hits.append(f"{f}:{n}: {name} ({mask(m.group(0))})")
        m = ASSIGNMENT.search(text)
        if m and not PLACEHOLDER.search(m.group(2)):
            hits.append(f"{f}:{n}: hard-coded {m.group(1)} ({mask(m.group(2))})")
        m = DB_URL.search(text)
        if m and m.group(3).lower() not in LOCAL_HOSTS and not PLACEHOLDER.search(m.group(2)):
            hits.append(f"{f}:{n}: database URL with a password ({mask(m.group(2))})")
    out = []
    for h in hits:
        if h not in seen:
            seen.add(h); out.append(h)
    return out


# ---------- message check --------------------------------------------------------------
def checker_path():
    checker = Path(__file__).resolve().parent / "check_message.py"
    return checker if checker.is_file() else None


def uses_conventional_commits(wd):
    top = git(["rev-parse", "--show-toplevel"], wd, check=False).strip() or wd
    if any(Path(top, c).exists() for c in COMMITLINT):
        return False, "repository has its own commitlint config"
    pkg = Path(top, "package.json")
    if pkg.is_file():
        try:
            if "commitlint" in json.loads(pkg.read_text()):
                return False, "repository has its own commitlint config"
        except (ValueError, OSError):
            pass
    subjects = [s for s in git(["log", "-20", "--no-merges", "--format=%s"], wd, check=False).splitlines() if s]
    if len(subjects) >= 5 and sum(bool(HEADER_RE.match(s)) for s in subjects) < len(subjects) * 0.6:
        return False, "recent log does not follow Conventional Commits"
    return True, ""


def read_message(commit, wd):
    if commit["reuse"] or commit["unreadable"] or (commit["amend"] and not commit["messages"] and not commit["file"]) or commit["no_edit"]:
        return None, "message not readable here"
    if commit["messages"]:
        return "\n\n".join(commit["messages"]), ""
    if commit["file"] and commit["file"] != "-":
        p = Path(wd, os.path.expanduser(os.path.expandvars(commit["file"])))
        if not p.is_file():
            return None, f"message file {commit['file']} not found yet"
        return p.read_text(errors="replace"), ""
    return None, "no message given (editor)"


def attribution_lines(text):
    return [ln.strip() for ln in text.splitlines() if not ln.startswith("#") and ATTRIBUTION_RE.match(ln)]


def check_message(text, wd):
    ok, why = uses_conventional_commits(wd)
    if not ok:
        return None, why
    checker = checker_path()
    if not checker:
        return None, "check_message.py not found"
    # --message=<text>: a message that starts with "-" is not read as an option
    r = subprocess.run([sys.executable, "-I", str(checker), f"--message={text}"], capture_output=True, text=True, timeout=20)
    out = r.stdout.strip()
    if r.returncode == 1 and re.search(r"^\s*ERROR\b", out, re.M):
        return (1, out), ""
    if r.returncode != 0:  # a crash or a usage error is the checker's failure, not the message's
        return None, f"check_message.py exited {r.returncode}: {(r.stderr or out).strip()[:300]}"
    return (0, out), ""


# ---------- main -------------------------------------------------------------------------
def emit(decision, reason=None, context=None):
    out = {"hookSpecificOutput": {"hookEventName": "PreToolUse"}}
    if decision:
        out["hookSpecificOutput"]["permissionDecision"] = decision
        out["hookSpecificOutput"]["permissionDecisionReason"] = reason
    if context:
        out["hookSpecificOutput"]["additionalContext"] = context
    print(json.dumps(out, ensure_ascii=False))


def main():
    event = json.load(sys.stdin)
    if event.get("tool_name") != "Bash":
        return
    cmd = (event.get("tool_input") or {}).get("command") or ""
    if not re.search(r"\bgit\b[\s\S]*\bcommit\b", cmd):
        return
    cwd = event.get("cwd") or os.getcwd()
    cmd2, bodies = extract_heredocs(cmd)
    try:
        calls = list(git_invocations(cmd2, cwd))
    except ValueError:  # unbalanced quotes: fall back to a plain staged scan of cwd
        calls = [("commit", [], cwd)]
    add_paths, add_all, add_update, reasons, context = [], False, False, [], []
    for sub, args, wd in calls:
        if sub == "add":
            if any(a in ("-A", "--all", ".", ":/") for a in args):
                add_all = True
            if any(a in ("-u", "--update") for a in args):
                add_update = True
            add_paths += [a for a in args if not a.startswith("-")]
            continue
        if sub != "commit":
            continue
        commit = parse_commit(args, bodies)
        # 1. secrets: a failure here propagates, and onFailure: "block" stops the commit
        lines, files, skipped = collect(wd, add_paths, add_all, add_update, commit)
        hits = scan(lines, files)
        log(f"scan {len(lines)} lines {len(files)} files hits={len(hits)} skipped={len(skipped)} {wd}")
        if skipped:
            context.append("git-commit-check did not scan part of this commit; check it by hand for secrets:\n- " + "\n- ".join(skipped[:20]))
        if hits:
            reasons.append("Possible secrets in this commit. Remove them (use an env var or a secret store), "
                           "unstage the file, or mark a false positive with a `gitleaks:allow` comment on that line:\n- "
                           + "\n- ".join(hits[:20]) + (f"\n- … and {len(hits) - 20} more" if len(hits) > 20 else ""))
        # 2. message: never blocks on its own failure
        try:
            text, why = read_message(commit, wd)
            attribution = attribution_lines(text) if text is not None else []
            if attribution:
                reasons.append("The commit message carries an attribution line; remove it (no Co-Authored-By or other attribution in commits):\n- "
                               + "\n- ".join(attribution))
            res, why = check_message(text, wd) if text is not None else (None, why)
        except Exception as e:  # noqa: BLE001
            res, why = None, f"message check failed: {e}"
        log(f"message: {why or res}")
        if res:
            code, output = res
            if code == 1:
                reasons.append("The commit message breaks Conventional Commits (conventional-commit skill, check_message.py):\n" + output)
            else:
                warns = [ln.strip() for ln in output.splitlines() if ln.strip().startswith("WARN")]
                if warns:
                    context.append("check_message.py warnings for this commit message (the commit goes ahead):\n" + "\n".join(warns))
    if reasons:
        emit("deny", "\n\n".join(reasons))
    elif context:
        emit(None, context="\n".join(context))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""PreToolUse hook (Bash, if: "Bash(git *push*)"): deny a push that reaches main or master.

git-ship allows Bash(git:*), so this hook is the guard for the default branch. It
denies a segment of the command when its push:
- names main or master as a destination (`main`, `HEAD:main`, `+main`, `x:refs/heads/master`);
- has no refspec, or pushes HEAD, while the current branch is main or master;
- uses --all or --mirror, which push every branch.
Enforces GH-10. Silent (exit 0, no output) when the push is allowed.
"""
import json
import os
import re
import shlex
import subprocess
import sys

PROTECTED = {"main", "master"}
SEPARATORS = re.compile(r"&&|\|\||;|\||\n")
GIT_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}
PUSH_OPTS_WITH_VALUE = {"-o", "--push-option", "--repo", "--receive-pack", "--exec"}


def current_branch(cwd):
    try:
        out = subprocess.run(
            ["git", "rev-parse", "--abbrev-ref", "HEAD"],
            cwd=cwd or None, capture_output=True, text=True, timeout=10,
        )
        return out.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def push_args(tokens, cwd):
    """(arguments after `push`, repository dir) when the tokens are a git push, else None."""
    if not tokens or tokens[0].rsplit("/", 1)[-1] != "git":
        return None
    repo = cwd or "."
    i = 1
    while i < len(tokens) and tokens[i].startswith("-"):
        if tokens[i] == "-C" and i + 1 < len(tokens):
            repo = os.path.join(repo, os.path.expanduser(tokens[i + 1]))
        i += 2 if tokens[i] in GIT_OPTS_WITH_VALUE else 1
    if i >= len(tokens) or tokens[i] != "push":
        return None
    return tokens[i + 1:], repo


def destination(refspec, branch):
    ref = refspec.lstrip("+")
    dst = ref.split(":", 1)[1] if ":" in ref else ref
    if dst in ("HEAD", "@", ""):
        dst = branch
    return dst.removeprefix("refs/heads/")


def reason_for(args, branch):
    positional, skip = [], False
    for a in args:
        if skip:
            skip = False
            continue
        if a in ("--all", "--mirror"):
            return f"`{a}` pushes every branch, main and master included"
        if a in PUSH_OPTS_WITH_VALUE:
            skip = True
            continue
        if not a.startswith("-"):
            positional.append(a)
    refspecs = positional[1:]
    if not refspecs:
        return f"no refspec while on `{branch}`" if branch in PROTECTED else None
    for spec in refspecs:
        if destination(spec, branch) in PROTECTED:
            return f"`{spec}` pushes to `{destination(spec, branch)}`"
    return None


def main():
    data = json.load(sys.stdin)
    command = (data.get("tool_input") or {}).get("command", "")
    cwd = data.get("cwd")
    for segment in SEPARATORS.split(command):
        try:
            tokens = shlex.split(segment)
        except ValueError:
            tokens = segment.split()
        found = push_args(tokens, cwd)
        if found is None:
            continue
        args, repo = found
        reason = reason_for(args, current_branch(repo))
        if reason:
            print(json.dumps({"hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": f"Blocked: {reason}. Rule GH-10 (git-ship references/gh-rules.md). "
                "Fix: push the feature branch with `git push -u origin <branch>` and open a PR.",
            }}))
            return


if __name__ == "__main__":
    main()

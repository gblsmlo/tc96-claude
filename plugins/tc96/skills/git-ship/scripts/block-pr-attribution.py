#!/usr/bin/env python3
"""PreToolUse hook (Bash, if: "Bash(gh pr *)"): deny a PR title or body that carries an attribution line.

Reads the text `gh pr create` or `gh pr edit` would send: --title, --body, and the file
named by --body-file. A Co-Authored-By or "Generated with Claude" line denies the command.
A body read from stdin (`-F -`) or a file that does not exist yet cannot be read here and
is let through.
Enforces CC-11. Silent (exit 0, no output) when the command is allowed.
"""
import json
import os
import re
import shlex
import sys
from pathlib import Path

ATTRIBUTION_RE = re.compile(r"^\s*(Co-Authored-By:|.*Generated with \[?Claude)", re.IGNORECASE)
SEPARATORS = {"&&", "||", ";", "|"}
TEXT_FLAGS = {"-t": "title", "--title": "title", "-b": "body", "--body": "body"}
FILE_FLAGS = {"-F", "--body-file"}


def pr_calls(command):
    try:
        tokens = shlex.split(command)
    except ValueError:
        tokens = command.split()
    for i, token in enumerate(tokens):
        if os.path.basename(token) == "gh" and tokens[i + 1:i + 2] == ["pr"] and tokens[i + 2:i + 3] in (["create"], ["edit"]):
            args = []
            for arg in tokens[i + 3:]:
                if arg in SEPARATORS:
                    break
                args.append(arg)
            yield args


def texts(args, cwd):
    out = []
    i = 0
    while i < len(args):
        arg, nxt = args[i], args[i + 1] if i + 1 < len(args) else None
        flag, _, inline = arg.partition("=") if arg.startswith("--") else (arg, "", None)
        value = inline if inline else nxt
        step = 1 if inline else 2
        if flag in TEXT_FLAGS and value is not None:
            out.append(value)
            i += step
        elif flag in FILE_FLAGS and value not in (None, "-"):
            path = Path(cwd, os.path.expanduser(os.path.expandvars(value)))
            if path.is_file():
                out.append(path.read_text(errors="replace"))
            i += step
        else:
            i += 1
    return out


def main():
    event = json.load(sys.stdin)
    if event.get("tool_name") != "Bash":
        return
    command = (event.get("tool_input") or {}).get("command") or ""
    cwd = event.get("cwd") or os.getcwd()
    found = []
    for args in pr_calls(command):
        for text in texts(args, cwd):
            found += [ln.strip() for ln in text.splitlines() if ATTRIBUTION_RE.match(ln)]
    if found:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": "Blocked: the PR title or body carries an attribution line. "
            "Rule CC-11 (git-ship references/conventional-commit-rules.md). "
            "Fix: remove these lines and run the command again:\n- " + "\n- ".join(found),
        }}))


if __name__ == "__main__":
    main()

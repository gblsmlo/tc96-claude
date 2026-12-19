"""PreToolUse hook: approves rm, mv and `git worktree remove` when every path
they touch sits inside a free folder; stays silent otherwise, so the normal
permission flow decides. Ask and deny rules still apply after an "allow", so
these commands must not be listed under permissions.ask for this to help.
"""

import json
import os
import shlex
import sys

UNSAFE = (";", "&", "|", "`", "$(", ">", "<", "\n", "*", "?", "[", "{", "~")


def free_roots(project_dir):
    uid = os.getuid()
    roots = [f"/tmp/claude-{uid}", f"/private/tmp/claude-{uid}"]
    if project_dir:
        roots.append(os.path.join(project_dir, ".claude", "worktrees"))
    roots += [p for p in os.environ.get("TC96_FREE_PATHS", "").split(":") if p]
    return [os.path.realpath(r) for r in roots]


def inside(path, cwd, roots):
    full = os.path.realpath(os.path.join(cwd, path))
    return any(full != r and full.startswith(r + os.sep) for r in roots)


def targets(argv):
    if argv[0] == "rm":
        flags, paths = [a for a in argv[1:] if a.startswith("-")], [a for a in argv[1:] if not a.startswith("-")]
        return paths if set("".join(flags)) <= set("-rRf") else None
    if argv[0] == "mv":
        return argv[1:] if not any(a.startswith("-") for a in argv[1:]) else None
    if argv[:3] == ["git", "worktree", "remove"]:
        return argv[3:] if not any(a.startswith("-") for a in argv[3:]) else None
    return None


def main():
    data = json.load(sys.stdin)
    command = (data.get("tool_input") or {}).get("command", "")
    if data.get("tool_name") != "Bash" or any(u in command for u in UNSAFE):
        return
    try:
        argv = shlex.split(command)
    except ValueError:
        return
    paths = targets(argv) if argv else None
    if not paths:
        return
    cwd = data.get("cwd") or os.getcwd()
    roots = free_roots(os.environ.get("CLAUDE_PROJECT_DIR") or cwd)
    if all(inside(p, cwd, roots) for p in paths):
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "allow",
            "permissionDecisionReason": "every path is inside a free folder",
        }}))


if __name__ == "__main__":
    main()

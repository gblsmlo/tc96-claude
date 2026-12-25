#!/usr/bin/env python3
"""PreToolUse hook (Bash): deny a push that reaches main or master, a forced push, and a
merge that bypasses branch protection.

Wired in the plugin's hooks.json for every session, with if: "Bash(git *push*)" and
"Bash(gh *--admin*)". It denies a segment of the command when its push:
- names main or master as a destination (`main`, `HEAD:main`, `+main`, `x:refs/heads/master`);
- has no refspec, or pushes HEAD, while the current branch is main or master, or while the
  branch pushes to main or master by its configuration (`@{push}`);
- uses --all or --mirror, which push every branch (GH-10);
- forces with --force, -f or a `+` refspec; --force-with-lease is allowed (GH-13);
and when a `gh pr merge` carries --admin (GH-07).
Silent (exit 0, no output) when the command is allowed.

It reads the command as text, so it cannot see a push made by a script, a git alias or a
package script, a destination held in a shell variable or a command substitution, a push
inside `eval` or `sh -c`, or a ref changed through the GitHub API.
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


def rev_parse(cwd, ref):
    try:
        out = subprocess.run(
            ["git", "rev-parse", "--abbrev-ref", ref],
            cwd=cwd or None, capture_output=True, text=True, timeout=10,
        )
        return out.stdout.strip() if out.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        return ""


def current_branch(cwd):
    return rev_parse(cwd, "HEAD")


def configured_destination(cwd):
    """The branch a push with no refspec reaches, without its remote: `origin/main` is `main`."""
    return rev_parse(cwd, "@{push}").split("/", 1)[-1]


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


def is_merge_with_admin(tokens):
    if not tokens or tokens[0].rsplit("/", 1)[-1] != "gh":
        return False
    return tokens[1:3] == ["pr", "merge"] and "--admin" in tokens


def reason_for(args, branch, repo):
    positional, skip = [], False
    for a in args:
        if skip:
            skip = False
            continue
        if a in ("--all", "--mirror"):
            return f"`{a}` pushes every branch, main and master included", "GH-10"
        if a == "--force" or (re.fullmatch(r"-[a-zA-Z]+", a) and "f" in a):
            return f"`{a}` forces the push", "GH-13"
        if a in PUSH_OPTS_WITH_VALUE:
            skip = True
            continue
        if not a.startswith("-"):
            positional.append(a)
    refspecs = positional[1:]
    if not refspecs:
        if branch in PROTECTED:
            return f"no refspec while on `{branch}`", "GH-10"
        configured = configured_destination(repo)
        if configured in PROTECTED:
            return f"no refspec while `{branch}` pushes to `{configured}`", "GH-10"
        return None
    for spec in refspecs:
        if destination(spec, branch) in PROTECTED:
            return f"`{spec}` pushes to `{destination(spec, branch)}`", "GH-10"
    for spec in refspecs:
        if spec.startswith("+"):
            return f"`{spec}` forces the push", "GH-13"
    return None


def deny(reason, rule, fix):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": f"Blocked: {reason}. Rule {rule} (git-ship references/gh-rules.md). Fix: {fix}",
    }}))


def main():
    data = json.load(sys.stdin)
    command = (data.get("tool_input") or {}).get("command", "")
    cwd = data.get("cwd")
    for segment in SEPARATORS.split(command):
        try:
            tokens = shlex.split(segment)
        except ValueError:
            tokens = segment.split()
        if is_merge_with_admin(tokens):
            deny("`--admin` merges past branch protection", "GH-07",
                 "merge without it once the required checks and reviews pass, or leave the merge to the person.")
            return
        found = push_args(tokens, cwd)
        if found is None:
            continue
        args, repo = found
        found_reason = reason_for(args, current_branch(repo), repo)
        if found_reason:
            reason, rule = found_reason
            fix = ("push the feature branch with `git push -u origin <branch>` and open a PR." if rule == "GH-10"
                   else "push without forcing; after a rebase of a branch of this session, use `--force-with-lease`.")
            deny(reason, rule, fix)
            return


if __name__ == "__main__":
    main()

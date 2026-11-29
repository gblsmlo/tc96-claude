#!/usr/bin/env python3
"""PreToolUse hook (Bash, Agent, GitHub MCP tools): only the git-ship agent on Haiku ships.

1. Bash. A command that commits, pushes, opens or merges a pull request (`git commit`,
   `git push`, `gh pr create`, `gh pr merge`, a writing `gh api .../pulls`) is denied
   unless the call comes from a git-ship subagent whose recorded model is a Haiku model.
   The model is read from the subagent's `agent-<agent_id>.meta.json`, the file Claude
   Code writes next to the session transcript, not from any field the caller controls.
2. Agent. Starting git-ship with a `model` other than haiku is denied, since the
   per-call `model` takes precedence over the agent's frontmatter.
3. GitHub MCP tools that open, merge or push are held to the rule of 1.

Fails closed: when the agent or its model cannot be established, the command is denied.
Silent (exit 0, no output) when the call is not a shipping action or is allowed.
Log: GIT_SHIP_GUARD_LOG=/path, default ${TMPDIR:-/tmp}/git-ship-guard.log.
"""
import json
import os
import re
import sys
import time
from pathlib import Path

AGENT = "git-ship"

GIT_WRITE = re.compile(r"\bgit\b(?:\s+(?:-[Cc]\s+\S+|--?[\w-]+(?:=\S+)?))*\s+(commit|push)\b")
GH_PR_WRITE = re.compile(r"\bgh\b(?:\s+--?[\w-]+(?:[=\s]\S+)?)*\s+pr\s+(create|merge)\b")
GH_API = re.compile(r"\bgh\s+api\b[^\n;&|]*")
GH_API_PULLS = re.compile(r"/pulls\b|\bpulls/")
GH_API_WRITE = re.compile(r"(?:-X|--method)\s*=?\s*['\"]?(?:POST|PUT|PATCH)\b|\s(?:-f|-F|--field|--raw-field|--input)\b", re.I)
MCP_WRITE = re.compile(r"^mcp__.*github.*__(create_pull_request|merge_pull_request|push_files|create_or_update_file)$", re.I)


def log(line):
    path = os.environ.get("GIT_SHIP_GUARD_LOG") or os.path.join(os.environ.get("TMPDIR", "/tmp"), "git-ship-guard.log")
    try:
        with open(path, "a") as f:
            f.write(f"{time.strftime('%Y-%m-%dT%H:%M:%S')} {line}\n")
    except OSError:
        pass


def deny(reason):
    log(f"deny {reason}")
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason,
    }}))


def shipping_action(event):
    """The action this call ships, or None."""
    name = event.get("tool_name") or ""
    tool_input = event.get("tool_input") or {}
    if MCP_WRITE.match(name):
        return name
    if name != "Bash":
        return None
    cmd = tool_input.get("command") or ""
    m = GIT_WRITE.search(cmd) or GH_PR_WRITE.search(cmd)
    if m:
        return m.group(0)
    for api in GH_API.finditer(cmd):
        if GH_API_PULLS.search(api.group(0)) and GH_API_WRITE.search(api.group(0)):
            return api.group(0)
    return None


def is_git_ship(agent_type):
    return agent_type == AGENT or agent_type.endswith(":" + AGENT)


def is_haiku(model):
    return model == "haiku" or model.startswith("claude-haiku")


def meta_candidates(transcript_path, agent_id):
    name = f"agent-{agent_id}.meta.json"
    tp = Path(transcript_path)
    if tp.name.startswith("agent-"):
        yield tp.with_suffix(".meta.json")
        yield tp.parent / name
    yield tp.with_suffix("") / "subagents" / name
    yield tp.parent / "subagents" / name


def subagent_meta(event):
    agent_id = event.get("agent_id") or ""
    transcript_path = event.get("transcript_path") or ""
    if not agent_id or not transcript_path or not re.fullmatch(r"[\w-]+", agent_id):
        return None
    for path in meta_candidates(transcript_path, agent_id):
        try:
            return json.loads(path.read_text())
        except (OSError, ValueError):
            continue
    return None


def check_spawn(event):
    tool_input = event.get("tool_input") or {}
    if not is_git_ship(tool_input.get("subagent_type") or ""):
        return
    model = tool_input.get("model")
    if model and not is_haiku(model):
        deny(f"{AGENT} runs only on haiku; start it without `model` or with model: haiku (got {model}).")


def check_ship(event, action):
    agent_type = event.get("agent_type") or ""
    where = f"agent_type={agent_type or '-'} agent_id={event.get('agent_id') or '-'}"
    if not is_git_ship(agent_type) or not event.get("agent_id"):
        deny(f"Commits, pushes and pull requests go through the {AGENT} agent on haiku; "
             f"delegate this step to it ({where}, action: {action}).")
        return
    meta = subagent_meta(event)
    if meta is None:
        deny(f"Could not read this {AGENT} run's model, so it cannot ship ({where}).")
        return
    model = meta.get("model") or ""
    recorded_type = meta.get("agentType") or ""
    if not is_git_ship(recorded_type):
        deny(f"This run is recorded as {recorded_type or 'an unknown agent'}, not {AGENT} ({where}).")
        return
    if not is_haiku(model):
        deny(f"This {AGENT} run uses {model or 'an unknown model'}; only haiku ships ({where}).")
        return
    log(f"allow {where} model={model} session={event.get('session_id') or '-'} action={action}")


def main():
    raw = sys.stdin.read()
    try:
        event = json.loads(raw)
        if event.get("tool_name") in ("Agent", "Task"):
            check_spawn(event)
            return
        action = shipping_action(event)
        if action:
            check_ship(event, action)
    except Exception as e:  # noqa: BLE001
        if GIT_WRITE.search(raw) or GH_PR_WRITE.search(raw) or GH_API.search(raw) or AGENT in raw:
            deny(f"git-ship-guard failed ({e}); shipping is blocked until it runs.")
        else:
            log(f"error {e}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""PreToolUse hook (Bash): deny a command that carries a database URL for a host that is not local.

Local means loopback, `host.docker.internal`, a single-label name (a compose service such
as `db`) or a name under `.localhost`, `.test` or `.local`. A host written as a shell
variable cannot be judged and is let through.
Enforces DRZ-MIG-08. Silent (exit 0, no output) when the command is allowed.
"""
import ipaddress
import json
import re
import sys

DB_URL = re.compile(r"\b(postgres(?:ql)?|mysql|mariadb|mongodb(?:\+srv)?)://([^\s'\"`<>|;&)]+)", re.I)
LOCAL_NAMES = {"localhost", "host.docker.internal"}
LOCAL_SUFFIXES = (".localhost", ".test", ".local")


def host_of(rest):
    authority = re.split(r"[/?#]", rest, maxsplit=1)[0]
    hostport = authority.rsplit("@", 1)[-1]
    if hostport.startswith("["):
        return hostport[1:].split("]", 1)[0]
    return hostport.split(":", 1)[0]


def is_local(host):
    host = host.lower().rstrip(".")
    if not host or "$" in host or "{" in host:
        return True
    try:
        return ipaddress.ip_address(host).is_loopback
    except ValueError:
        pass
    return host in LOCAL_NAMES or "." not in host or host.endswith(LOCAL_SUFFIXES)


def main():
    data = json.load(sys.stdin)
    command = (data.get("tool_input") or {}).get("command", "")
    for match in DB_URL.finditer(command):
        host = host_of(match.group(2))
        if not is_local(host):
            print(json.dumps({"hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": f"Blocked: the database URL points at `{host}`, which is not a local host. "
                "Rule DRZ-MIG-08 (plugins/tc96/docs/stack/drizzle/drizzle-migrations.md). "
                "Fix: use a local database (localhost, a compose service), or hand the command "
                "back to the person to run against the remote one.",
            }}))
            return


if __name__ == "__main__":
    main()

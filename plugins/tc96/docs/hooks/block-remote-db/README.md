---
description: "The block-remote-db hook: denies a command that carries a database URL whose host is not local; when it runs, what it denies and what it lets through."
docs:
  - https://code.claude.com/docs/en/hooks.md
---

# block-remote-db

Script: [`hooks/block-remote-db.py`](../../../hooks/block-remote-db.py)

Rule enforced: `DRZ-MIG-08` ([Drizzle migrations](../../drizzle/drizzle-migrations.md)).

Before each Bash command that carries a database URL, the hook checks the URL's host. If the host is not local, it denies the command and returns the reason to Claude.

**Why it exists:** migrations, seeds and `psql` against the local database are routine and run without a question. The same command with the URL of a remote database can destroy production data, and no permission rule tells the two apart.

## When it runs

- **Event:** `PreToolUse`, with matcher `Bash` and one `if` per scheme: `Bash(*postgres*://*)`, `Bash(*mysql://*)`, `Bash(*mariadb://*)`, `Bash(*mongodb*://*)`.
- **`timeout`:** 15 s.
- **`onFailure: block`:** if the hook itself fails (error or timeout), the command is blocked.
- **Where it is wired:** in the plugin's `hooks.json`, for the whole session.

## What it does

It looks in the command for every `postgres://`, `postgresql://`, `mysql://`, `mariadb://`, `mongodb://` or `mongodb+srv://` URL and reads the host of each.

Local hosts, which pass:

- a loopback address (`127.0.0.1`, `::1`) and `localhost`;
- `host.docker.internal`;
- a name with no dot, such as `db`, which is a compose service;
- a name ending in `.localhost`, `.test` or `.local`.

Any other host is denied, including a private network IP (`10.x`, `192.168.x`).

## Responses

- **Allowed:** exits 0 with no output.
- **Denied:** `permissionDecision: "deny"` with the reason, which follows the blocking message shape of `WRITE-10`:

```
Blocked: the database URL points at `db.abc.supabase.co`, which is not a local host. Rule DRZ-MIG-08 (plugins/tc96/docs/drizzle/drizzle-migrations.md). Fix: use a local database (localhost, a compose service), or hand the command back to the person to run against the remote one.
```

## Requirements

- `python3` on the PATH.

## Manual test

```bash
printf '%s' '{"tool_input":{"command":"psql postgres://u:p@db.example.com/app"}}' | python3 -I plugins/tc96/hooks/block-remote-db.py
```

It prints JSON with `"permissionDecision": "deny"`. With the host changed to `localhost`, it prints nothing.

Tested on 2026-12-18 by calling the script directly: 8 commands with a local host or no URL and 6 with a remote host. All gave the expected result. It has not yet been seen firing in a real Claude Code session.

## Limitations

- **It reads only the command Claude typed.** A URL that comes from an `.env` file or from inside a script (`bun run db:migrate`) is not in the command and passes.
- **A host written as a variable passes** (`postgres://u@$DB_HOST/app`): the hook does not know the value.
- **It does not accept a `*_LOG` debug variable**, unlike the package's other hooks.

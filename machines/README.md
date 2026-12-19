# Machine overrides

Settings that only one machine needs: a local path, a model, a sandbox
exception, an MCP server that only runs there.

## How it works

- Name the file after the machine's short hostname: `$(hostname -s).settings.json`,
  for example `Gabriels-Mac-mini.settings.json`.
- `bin/install.sh` merges it over `home/settings.json` with `jq '.[0] * .[1]'`
  and writes the result to `~/.claude/settings.json`.
- Objects merge key by key. Arrays are replaced, not appended: an override
  that sets `permissions.allow` must repeat the base entries it keeps.
- Without an override file, `~/.claude/settings.json` is a link to
  `home/settings.json`, so changes made by Claude Code land in this
  repository.
- With an override file, `~/.claude/settings.json` is a generated copy.
  Changes made there are lost on the next install: move them into
  `home/settings.json` or into the override. `bin/doctor.sh` reports the
  drift.

Secrets never go here. Keep them in the environment or in a password
manager.

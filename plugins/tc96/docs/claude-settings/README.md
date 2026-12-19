# Claude Code settings: decisions and setup

How to decide where a Claude Code setting lives, which permissions a project starts with, and how the files stay in sync across machines without leaking secrets. Checked against the official docs for Claude Code 2.1.341 (sources at the end).

## 1. The four scopes

| Scope | File | Versioned | Holds |
|---|---|---|---|
| Managed | `/etc/claude-code/managed-settings.json` (Linux, WSL), `/Library/Application Support/ClaudeCode/managed-settings.json` (macOS), plus `managed-settings.d/*.json` | No, installed by MDM or provisioning | Rules nobody can turn off |
| Project, local | `.claude/settings.local.json` | **Never** | One person's tweaks for one repository |
| Project, shared | `.claude/settings.json` | **Yes**, reviewed in PRs | The team's rules for the repository |
| User | `~/.claude/settings.json` | In a private dotfiles repository | One person's defaults for every project |

Precedence, highest first: managed, then `--settings` on the command line, then project local, then project shared, then user.

Three rules decide most surprises:

- **Lists merge, they do not override.** `permissions.allow`, `ask` and `deny` from every scope are combined. The exceptions that replace instead of merging are `fallbackModel`, `modelPicker`, `availableModels` and `modelSettings`.
- **Deny wins everywhere.** Rules are checked deny, then ask, then allow. A deny in any scope beats an allow in any other.
- **Project allow rules wait for trust.** `permissions.allow` and `additionalDirectories` in `.claude/settings.json` only take effect after the folder's trust dialog is accepted.

`settings.local.json` is added to git's global excludes only when Claude Code creates it. A file created by hand is not ignored: list `.claude/settings.local.json` in the project's `.gitignore`.

## 2. Where a setting goes

| The setting | Scope |
|---|---|
| Must hold for every repository and every person in the org | Managed |
| Protects the repository: secret files, destructive git, publishing | Project, shared (`deny` / `ask`) |
| A command every contributor runs: tests, lint, typecheck | Project, shared (`allow`) |
| A path, tool or service only on your machine | Project, local |
| Your taste: model, output style, status line, notifications | User |
| A hook the repository depends on (format, commit checks) | Project, shared, script under `.claude/hooks/` |
| A hook that only serves you (desktop notification) | User |
| An MCP server the project needs | `.mcp.json` (no secrets), enabled by name in project settings |
| A secret, token or API key | **No settings file.** See section 6 |

When two scopes fit, pick the narrower one. A rule moves up a scope only after it proved itself in the lower one.

## 3. Permission rules

### Syntax

| Tool | Form | Notes |
|---|---|---|
| Read, Edit | `Read(./.env)`, `Read(./secrets/**)` | gitignore patterns. `//` absolute, `~/` home, `/` relative to the settings file, `./` or nothing relative to the working directory. A `Read` deny also blocks Edit and Write on the same path. |
| Bash | `Bash(npm run test *)` | Space plus `*` is the current form. `Bash(npm run test:*)` is still accepted and means the same, only at the end of the pattern. Deny and ask prefix rules also match commands chained with `&&`, `;` or `|`. |
| WebFetch | `WebFetch(domain:example.com)`, `WebFetch(domain:*.example.com)` | `WebFetch` alone in `deny` removes the tool. |
| MCP | `mcp__server`, `mcp__server__*`, `mcp__server__tool` | |
| Skill | `Skill(plugin:name)` | |

### Deny baseline for any repository

Start every project with these and remove a line only with a reason:

```json
"deny": [
  "Read(./.env)",
  "Read(./.env.*)",
  "Read(./secrets/**)",
  "Read(./**/*.pem)",
  "Read(./**/*.key)",
  "Read(~/.ssh/**)",
  "Read(~/.aws/**)",
  "Read(~/.config/gcloud/**)",
  "Bash(git push*--force*)",
  "Bash(git push* -f*)",
  "Bash(git push*--no-verify*)",
  "Bash(git commit*--no-verify*)",
  "Bash(git reset --hard*)",
  "Bash(rm -rf*)"
]
```

`./.env.*` also matches `.env.example`, and an `allow` cannot reopen it because deny wins. If the agent must read the example, replace `./.env.*` with the real files (`Read(./.env.local)`, `Read(./.env.production)`).

### When a command earns `allow`

All four must hold:

1. It is read-only, or its writes stay inside the repository and are undone by git.
2. It does not reach the network, or reaches only hosts the project already depends on.
3. The pattern cannot be widened by its arguments. `Bash(npm run test *)` is fine; `Bash(npm *)` also allows `npm publish`.
4. You approved it by hand several times already. `/fewer-permission-prompts` lists the candidates from your transcripts.

Never allow: `Bash`, `Bash(*)`, `Bash(sudo *)`, `Bash(curl *)`, `Bash(bash *)`, `Bash(sh -c *)`, `WebFetch` without a domain, `mcp__*`.

### `ask` instead of `allow`

Anything visible outside the machine or hard to undo: `git push`, `gh pr merge`, `npm publish`, `docker push`, migrations, deploys.

### Mode and bypass

- `permissions.defaultMode`: keep `default` in shared files. `acceptEdits`, `auto` or `plan` are personal and go in local or user settings.
- `permissions.disableBypassPermissionsMode: "disable"` in the project or managed file keeps `--dangerously-skip-permissions` out of that repository.

## 4. Sandbox

```json
"sandbox": {
  "enabled": true,
  "network": { "allowedDomains": ["registry.npmjs.org", "github.com"] }
}
```

- The sandbox limits what Bash can touch on disk and on the network. The docs state it is not a security boundary on its own: keep the deny rules.
- `excludedCommands` lists commands that cannot run inside it (for example Docker). Each entry is a hole: keep the list short and put those commands in `ask`.
- `autoAllowBashIfSandboxed` skips prompts for sandboxed Bash. Personal choice: user or local scope, not the shared file.
- `failIfUnavailable: true` makes a session fail instead of running unsandboxed when the sandbox cannot start.

## 5. MCP servers

- Project servers live in `.mcp.json` at the repository root. Interactive sessions ask before loading them. **Headless runs (`claude -p`) and the Agent SDK load them without asking.**
- Keep `enableAllProjectMcpServers` off and list each approved server in `enabledMcpjsonServers`. Use `disabledMcpjsonServers` or `--strict-mcp-config` to block.
- `.mcp.json` never holds a token. Reference an environment variable (`"${GITHUB_TOKEN}"`) that the shell or a secret manager provides.
- Allow MCP tools one by one (`mcp__chrome-devtools__take_snapshot`), never a whole server whose tools write.

## 6. Secrets

- No secret in any settings file, `.mcp.json`, `CLAUDE.md` or hook script, versioned or not. Local files are read by tools, backed up and copied between machines.
- API credentials: `apiKeyHelper` points to a script that prints the key, read from a secret manager (1Password CLI, `pass`, the OS keychain).
- MCP and tool tokens: environment variables loaded by the shell from the secret manager, never exported from a dotfile in plain text.
- The deny baseline in section 3 keeps the agent from reading the files where secrets usually leak.

## 7. Hooks

```json
"hooks": {
  "PreToolUse": [
    {
      "matcher": "Bash|Edit|Write",
      "hooks": [{ "type": "command", "command": ".claude/hooks/block-secrets.sh" }]
    }
  ]
}
```

- A hook runs with your user's full rights, outside the permission rules. A hook in `.claude/settings.json` runs for everyone who opens the repository: review hook scripts like production code.
- Scripts live in `.claude/hooks/`, versioned, executable, with no network access unless that is their job.
- A `PreToolUse` hook that exits with code 2 blocks the call; its stderr goes back to Claude as the reason.
- Managed `allowManagedHooksOnly` makes only managed hooks run, for orgs that cannot review project hooks.

## 8. Starter files

### `.claude/settings.json` (versioned)

```json
{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "defaultMode": "default",
    "disableBypassPermissionsMode": "disable",
    "deny": [
      "Read(./.env)",
      "Read(./.env.*)",
      "Read(./secrets/**)",
      "Read(./**/*.pem)",
      "Read(./**/*.key)",
      "Read(~/.ssh/**)",
      "Read(~/.aws/**)",
      "Bash(git push*--force*)",
      "Bash(git push* -f*)",
      "Bash(git push*--no-verify*)",
      "Bash(git commit*--no-verify*)",
      "Bash(git reset --hard*)",
      "Bash(rm -rf*)"
    ],
    "ask": [
      "Bash(git push *)",
      "Bash(gh pr merge *)",
      "Bash(npm publish *)"
    ],
    "allow": [
      "Bash(git status*)",
      "Bash(git diff*)",
      "Bash(git log*)",
      "Bash(bun run test*)",
      "Bash(bun run lint*)",
      "Bash(bun run typecheck*)"
    ]
  },
  "sandbox": { "enabled": true },
  "enableAllProjectMcpServers": false,
  "enabledMcpjsonServers": []
}
```

### `.claude/settings.local.json` (never versioned)

```json
{
  "permissions": {
    "allow": ["Bash(docker compose up *)"],
    "additionalDirectories": ["../shared-lib"]
  }
}
```

### `~/.claude/settings.json` (dotfiles)

```json
{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "deny": ["Read(~/.ssh/**)", "Read(~/.aws/**)", "Read(~/.config/gcloud/**)"]
  },
  "cleanupPeriodDays": 30
}
```

### `.gitignore`

```
.claude/settings.local.json
.claude/worktrees/
```

## 9. Sync across machines

### Project scope: git

- `.claude/` is committed and changes only through PRs.
- `CODEOWNERS` gives the folder an owner, so a permission change always needs review:

  ```
  /.claude/   @org/platform
  /.mcp.json  @org/platform
  ```

- CI validates every change to these files:
  - the JSON parses and matches the `$schema`;
  - `allow` holds none of the entries from "Never allow" in section 3;
  - `env` and `.mcp.json` hold no literal that looks like a secret (`sk-`, `ghp_`, `AKIA`, `-----BEGIN`);
  - every hook command points to a file under `.claude/hooks/` that exists.
- Other machines get the change on `git pull`.

### User scope: a private dotfiles repository

- Keep `settings.json`, `CLAUDE.md`, `hooks/`, `agents/` and `docs/` in a private git repository and symlink them into `~/.claude/`. `install.sh` in this repository already does this for agents, hooks, docs and referencias; `settings.json` follows the same pattern.
- **Never sync** these files from `~/.claude/`: `.credentials.json`, `.claude.json`, `history.jsonl`, `file-history/`, `plans/`, `backups/`, `projects/`, `shell-snapshots/`, `debug/`. They hold sessions, tokens or local history.
- Pull on every machine automatically, fast-forward only, so a conflict fails loudly instead of merging silently. Either option works:
  - a systemd user timer (or launchd agent) running `git -C ~/dotfiles pull --ff-only`;
  - a `SessionStart` hook in the user settings running the same command with `|| true`, so an offline start still works.
- Edit on any machine, commit and push from there. The other machines catch up on the next pull.

### Managed scope: provisioning

- For a team, ship `managed-settings.json` through MDM, Ansible or the machine image, not through git pulls on laptops.
- Managed-only keys that lock the lower scopes: `allowManagedPermissionRulesOnly`, `allowManagedHooksOnly`, `allowManagedMcpServersOnly`.

## 10. Setup checklist for a new repository

1. Copy the starter `.claude/settings.json` from section 8.
2. Adjust `allow` to the project's real scripts (`package.json`, `Makefile`), checking each against the four criteria in section 3.
3. Add the repository's own deny paths (credential folders, generated keys, production dumps).
4. Add `.claude/settings.local.json` to `.gitignore`.
5. Add the `CODEOWNERS` lines and the CI checks from section 9.
6. List MCP servers in `.mcp.json` without tokens and enable each by name.
7. Open a session, accept the trust dialog and run `/permissions` to see the merged rules.

## 11. Review checklist for a settings PR

- [ ] No new `allow` that matches "Never allow" or widens through its arguments.
- [ ] Every new destructive or outward command is in `ask` or `deny`, not `allow`.
- [ ] No secret, token or personal path in the diff.
- [ ] New hooks point to versioned scripts that were read in this PR.
- [ ] New MCP servers are enabled by name, with tools allowed one by one.
- [ ] Personal preferences (`defaultMode`, `autoAllowBashIfSandboxed`, model) stayed out of the shared file.

## Sources

- Settings and scopes: https://code.claude.com/docs/en/settings
- Settings keys: https://code.claude.com/docs/en/settings-reference
- Managed settings: https://code.claude.com/docs/en/managed-settings
- Permission rules: https://code.claude.com/docs/en/permissions
- Security: https://code.claude.com/docs/en/security
- Sandbox: https://code.claude.com/docs/en/sandboxing
- MCP: https://code.claude.com/docs/en/mcp

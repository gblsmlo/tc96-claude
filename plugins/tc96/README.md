# tc96 plugin

Skills, agents, commands, hooks and MCP servers shared by every machine and
project that uses the tc96 harness.

| Folder       | Holds                                                    |
| ------------ | -------------------------------------------------------- |
| `skills/`    | One folder per skill: `SKILL.md`, `references/`, `scripts/` |
| `agents/`    | Subagents, one `<name>.md` each                          |
| `commands/`  | Slash commands, one `<name>.md` each                     |
| `hooks/`     | `hooks.json` and the scripts it calls                    |
| `.mcp.json`  | MCP servers the plugin starts                            |
| `docs/`      | The origin of every foundation and stack guide (`KNOW-12`) |
| `evals/`     | Cases for `claude plugin eval`                           |

## Install

```bash
claude plugin marketplace add <path-or-github-repo>
claude plugin install tc96@tc96
```

`bin/install.sh` at the repository root does both.

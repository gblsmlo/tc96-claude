# Gains and losses of each `decide` key

A `decide` line means the project does a thing its own way. Fill each row with
what this project uses, then ask the person. Gains and losses below are of
moving to the harness's way; keeping the project's way swaps them.

## Contents

1. `tool.formatter`
2. `tool.linter`
3. `tool.githooks`
4. The record
5. The review record

## 1. `tool.formatter`

Harness's way: `bun fmt`, configured by `[fmt]` in `bunfig.toml` or
`.oxfmtrc.json` at the root.

| Moving gains | Moving loses |
| --- | --- |
| The plugin's edit hook (`bun-format.sh`) formats each file the agent writes, with the same config as `format:check` (`TOOL-02`) | One commit that reformats the files the two styles disagree on, alone (`TOOL-11`) |
| One dependency less: the formatter ships with the runtime | Editor integrations of the current formatter; the options Bun's formatter lacks |
| | Bun's documentation does not say whether `bun fmt` is stable (`docs/stack/lint-enforcement.md`); its options may change between versions (`TOOL-05`) |

## 2. `tool.linter`

Harness's way: `bun lint`, configured by `.oxlintrc.json` or `[lint]` in
`bunfig.toml`; the import zones of `docs/stack/lint-enforcement.md`.

| Moving gains | Moving loses |
| --- | --- |
| The edit hook applies safe fixes with the same config the `lint` script checks (`TOOL-02`) | Every rule of the current linter with no equivalent: list them before deciding |
| The boundary zones of `lint-enforcement.md` are written and verified for `bun lint` (Feature Architecture § 13) | Tools the `lint` script chains that are not linters (`knip`, a custom check): keep them as their own scripts |
| | The same stability caveat as `bun fmt`; Biome is the documented alternative when a stable linter is needed |

When the script already runs `oxlint` with the config `bun lint` reads, the
difference is only the command: say so, the loss is small.

## 3. `tool.githooks`

Harness's way: Lefthook, installed by `prepare` (`docs/stack/typescript/lefthook.md`).

| Moving gains | Moving loses |
| --- | --- |
| The hook budgets and commands of `docs/foundations/tooling.md` § 4 are written for Lefthook | The current manager's config, rewritten in one commit (`TOOL-11`) |
| One manager across the projects on the harness | Hooks that depend on the current manager's features |

Whichever is kept, nobody bypasses a hook to finish a task (`TOOL-07`); a hook
config or comment that teaches how to skip hooks is a finding on its own.

## 4. The record

One file in `docs/decisions/`, from `_template.md`, with the line that the
audit reads:

```markdown
# NNNN Keep oxlint as the lint command

Status: accepted
Audit: tool.linter

Context: the audit found `lint` running `oxlint && knip`.
Decision: keep it; `bun lint` reads the same `.oxlintrc.json`.
Gains: … Losses: …
```

A record that moves to the harness's way needs no `Audit:` line: the check
passes once the change lands.

## 5. The review record

A `judge` line passes the same way, once its review returns no critical
finding. The record names the commit reviewed and each review's counts:

```markdown
# NNNN Stack review with no critical finding

Status: accepted
Audit: stack.review

Context: the audit asked for react-review, zod and elysia on commit abc1234.
Decision: the level holds; react-review 0 critical, zod 0, elysia 0.
Open: the high and medium findings, each with its own pull request.
```

A large change to the code reviewed calls for the review again; the record is
then replaced, not kept.

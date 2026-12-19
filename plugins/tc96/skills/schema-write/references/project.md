---
description: What to read in the project before writing a contract, what needs the person's yes, and the report shape.
---

# Project

Read once per task, before any file is written; a question only reads the
rows its answer needs.

## 1 What to read

A capability is a permanent area of what the product does ("invoices",
"who may do what"). `<c>` is its key as the project writes it in folder
names (`invoices`); `<root>` is the folder of the root `package.json`. The
spec is the story or feature document the request names: its acceptance
criteria and its data.

| Fact | How | Write down |
| --- | --- | --- |
| The spec | the document the request names, or the criteria written in the request | its path, or none |
| The shape | `<root>/package.json` has `workspaces`: monorepo. A client app calls `createServerFn` (`grep -rl createServerFn <root>/apps --include=*.ts`): monorepo + BFF. Neither: single app | `single`, `mono` or `bff` |
| Server code | `grep -rl -e "new Elysia(" -e "new Hono(" -e "createServerFn" -e "Bun.serve" <root> --include=*.ts --exclude-dir=node_modules` | present, or none: the app only calls an API we do not own |
| Contracts that exist | `find <root> -name '*.contract.ts' -not -path '*/node_modules/*'` | each path, and the `exports` entry of its `package.json` |
| The capability package | `<root>/packages/core/<c>/package.json` | present or not |
| The shared kernel | `<root>/packages/core/shared/package.json`: the package of domain values several capabilities share | present or not |
| The problem shape | `grep -rli "problem" <root>/packages <root>/apps <root>/src --include=*.ts --exclude-dir=node_modules`, then read each hit | the file that declares it, or none |
| The table | `grep -rn "pgTable(['\"][a-z_]*<c>" <root> --include=*.ts --exclude-dir=node_modules`: a table whose name holds the key (`invoices`, `customer_invoices`) | its file, or none |
| The route | `grep -rn "/<c>" <root>/apps <root>/src --include=*.ts --exclude-dir=node_modules`, then keep the route definitions | its file, or none |
| Consumers, when a contract changes | `grep -rln "<schema or type name>" <root> --include=*.ts --include=*.tsx --exclude-dir=node_modules` | each file outside the contract |
| Which Zod | `python3 ${CLAUDE_SKILL_DIR}/../zod/scripts/zod_version.py <folder that holds or will hold the contract>`, read as `../../zod/references/project.md` § 1 says | the API and the import line |

`${CLAUDE_SKILL_DIR}` is this skill's folder, set by Claude Code.

## 2 What needs the person's yes

Ask with the text in the last column, then wait. Write nothing in the file
the question is about until answered.

| Case | Ask |
| --- | --- |
| No spec and no criteria in the request | "Which story, feature or criteria does this contract serve?" |
| The capability package does not exist | "The contract needs `packages/core/<c>`, which does not exist. Should it be created, or does the contract belong to another capability?" |
| `mono` or `bff`, and the shared kernel does not exist | "The problem shape and the version belong in `packages/core/shared`, which does not exist. Create it with a `./contract` entry?" |
| `single`, server code present, no `*.contract.ts` file | "Where should contracts live in this app? I propose `src/features/<c>/<c>.contract.ts` and `src/shared/shared.contract.ts`." |
| The change removes a field, narrows a rule or renames something a consumer uses | the row "Change a shared schema in a breaking way" of `../../zod/references/project.md` § 4, with the consumers found in § 1 |
| A field, a code or a status the spec leaves open | "The spec does not say `<what>`. What should `<command>` do when `<case>`?" |
| zod is not installed, or the task needs another zod version | the row "Add zod to a project" or "Change the installed zod version" of `../../zod/references/project.md` § 4 |

## 3 Report

End every task with this block, in this order. Leave a line out only when
it has nothing to say.

```text
Contract: <file> — exported as <package>/<entry>; shape <single|mono|bff>; zod api <3|4>
Commands: <command> — <method path> — input <schemas> — answer <schema> — refusals <refusal, ...>
Changed: <file:line> — <what> (<rule ID or reference §>)
Types: <each exported type> — output, or input where they differ
Proofs: <n> <name> → <command> → <exit>; not run: <which and why>
Owed: <proof> — <file> — <assertions> — written with <the table | the route>
Assumptions: <each default picked without the person's answer>
Open: <each question of § 2 not answered>
```

An `Owed` line names the file and its assertions so whoever builds the
table or the route writes the test without reading this conversation.

---

## References

- [../../zod/references/project.md](../../zod/references/project.md)

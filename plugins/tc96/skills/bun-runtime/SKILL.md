---
name: bun-runtime
description: "Writes Bun runtime code by the BUN-RT-* and BUN-CORE-* rules: files, env vars, subprocesses, passwords, --watch vs --hot, Bun API vs node:*. Not for installs (bun-workspace), Node migration (bun-migrate) or tests (bun-test-build)."
tags:
  - skill
  - bun
  - backend
docs:
  - /oven-sh/bun
  - ../../docs/bun/bun.md
  - ../../docs/bun/bun-runtime-and-apis.md
rules:
  - BUN-CORE
  - BUN-PKG
  - BUN-RT
  - BUN-SYS
---

# bun-runtime

Write or change application code that calls the Bun runtime (files, environment, subprocesses, passwords, watch mode), apply the rules each situation needs, run the self-check and report with the rule IDs. The skill points to the rules and does not copy their text. Signatures, options and per-version behavior come from Context7 (`/oven-sh/bun`); the rule and its ID come from the Bun notes.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Bun](../../docs/bun/bun.md) | § 2 the binary is runtime, package manager, bundler and runner; § 6 the `BUN-CORE-*` rules | step 1 |
| [Bun - Runtime and APIs](../../docs/bun/bun-runtime-and-apis.md) | the `BUN-RT-*` rules and the API behind them | step 1 |
| [binary-invariants.md](references/binary-invariants.md) | the five invariants that hold in any task | step 2 |
| [file-env-process.md](references/file-env-process.md) | file, `.env`, process and shell | step 3 |
| [hash-and-watch.md](references/hash-and-watch.md) | hashing and passwords, `--watch` × `--hot` | step 4 |
| [self-check.md](references/self-check.md) | the checklist | step 5 |
| [antipatterns.md](references/antipatterns.md) | the grid, with IDs | any step, to name a finding |
| [id-map.md](references/id-map.md) | the 43 `BUN-CORE/RT/PKG/SYS-*` by satellite and section | any step, to find a rule |
| [example.md](references/example.md) | worked case | before the first task |
| `scripts/self-check.sh` | runs the mechanical items | step 5 |
| `scripts/generate-id-map.sh` | regenerates the map across the three runtime, package and migration skills | after a change to the Bun notes |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `Bun.file` read the file?") | Find the rule by ID in id-map.md and answer from it. Write nothing. |
| Dependency, lockfile, workspace, `trustedDependencies` | `bun-workspace`. |
| Code that came from Node and does not run | `bun-migrate`; "it works in Node" is not evidence (`BUN-CORE-05`). |
| Writing a test, or reviewing a suite | `bun-test-build`, `bun-test-review`. |
| An HTTP route, or persistence | `elysia-build`, `drizzle-schema`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Load the rules.** Read [Bun](../../docs/bun/bun.md) § 2 and § 6, then [Bun - Runtime and APIs](../../docs/bun/bun-runtime-and-apis.md).
2. **Apply the invariants of the binary.** Read binary-invariants.md. `BUN-CORE-02` costs most: Bun transpiles TypeScript and does not type-check, so a project without `tsc --noEmit` in CI has decorative types.
3. **File, environment, process and shell.** Read file-env-process.md. The recurring decision is Bun API × `node:*` module, and it flips when the code has to run outside the `bun` process (`BUN-CORE-01`).
4. **Hashing, passwords, watch.** Read hash-and-watch.md. A password is `Bun.password`, never `createHash`: a generic hash for a password is a security finding, not a style one. `--hot` keeps process state and `--watch` restarts, so a server with global state behaves differently between them ("only reproduces in dev").
5. **Self-check.** Run from the project root:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" src
   tsc --noEmit
   ```

6. **Close and report.** Report with the rule IDs, then answer in order:
   1. Does `tsc --noEmit` run in CI? If not, that is the first finding.
   2. If the code uses the `Bun` global, it only runs under the `bun` process: declare that when the library is published.
   3. Declare what you did not verify.

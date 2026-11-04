---
name: bun-runtime
description: Use when code calls the Bun runtime — reading or writing a file, loading and validating an environment variable, running a subprocess or shell command, hashing a password, choosing between --watch and --hot, or choosing a Bun API over a node:* module. Writes it by the BUN-RT-* and BUN-CORE-* rules, with an executable self-check. Not for installing a package or changing the workspace (bun-workspace), migrating Node code that does not run (not covered here), or writing tests (bun-test-build).
source: "[Bun - Runtime and APIs](.claude/docs/bun/bun-runtime-and-apis.md)"
docs:
  - /oven-sh/bun
tags:
  - skill
  - bun
  - backend
---

# bun-runtime

> **Source of this skill:** [Bun - Runtime and APIs](.claude/docs/bun/bun-runtime-and-apis.md), with the [Bun](.claude/docs/bun/bun.md) hub as the router.
> This skill **does not contain** the text of the rules nor the API surface — it says what to decide and what to check.
> **API surface:** resolve it through Context7 — `/oven-sh/bun`. Signature, option and per-version behavior come from there; the rule and the ID come from the family docs.

---

## When to use

Writing application code that uses the runtime.

| Situation | Go to |
| --- | --- |
| dependency, lockfile, workspace, `trustedDependencies` | `bun-workspace` |
| code that came from Node and does not run | `bun-migrate` |
| writing a test | `bun-test-build` · reviewing a suite | `bun-test-review` |
| HTTP route | `elysia-build` · persistence | `drizzle-review` |

---

## Minimum loading

| Order | Load |
| --- | --- |
| 1 | [Bun](.claude/docs/bun/bun.md) § 2 (the binary is runtime, package manager, bundler and runner) |
| 2 | [Bun](.claude/docs/bun/bun.md) § 6 — `BUN-CORE-*` |
| 3 | [Bun - Runtime and APIs](.claude/docs/bun/bun-runtime-and-apis.md) |

References in this skill:

| File | What for |
| --- | --- |
| `.claude/skills/bun-runtime/references/binary-invariants.md` | the five invariants that hold in any task |
| `.claude/skills/bun-runtime/references/file-env-process.md` | file, `.env`, process and shell |
| `.claude/skills/bun-runtime/references/hash-and-watch.md` | hashing and passwords, and `--watch` × `--hot` |
| `.claude/skills/bun-runtime/references/self-check.md` | the checklist |
| `.claude/skills/bun-runtime/references/antipatterns.md` | the grid, with IDs |
| `.claude/skills/bun-runtime/references/id-map.md` | the 43 `BUN-CORE/RT/PKG/SYS-*` by satellite and section |
| `.claude/skills/bun-runtime/references/example.md` | worked case |
| `.claude/skills/bun-runtime/scripts/self-check.sh` | runs the mechanical items |
| `.claude/skills/bun-runtime/scripts/generate-id-map.sh` | regenerates the map across the three runtime/package/migration skills |

---

## Step 1 — The invariants of the binary

**`BUN-CORE-02` is the one that costs most:** Bun transpiles TypeScript and **does not type-check**. Without `tsc --noEmit` in CI, the project has **decorative types** — the error only shows up when the wrong value arrives at runtime.

And `BUN-CORE-03`: adding `jest`, `ts-node`, `nodemon` or `dotenv` requires **justifying** why the built-in equivalent does not do the job.

---

## Step 2 — File, environment, process and shell

`.claude/skills/bun-runtime/references/file-env-process.md`. The recurring decision is **Bun API × `node:*` module** — and it flips when the code has to run outside the `bun` process (`BUN-CORE-01`).

---

## Step 3 — Hashing and passwords

**A password is `Bun.password`** (argon2id by default), never `createHash` — using a generic hash for a password is a **security** finding, not a style one.

---

## Step 4 — `--watch` × `--hot`

`--hot` **keeps process state**; `--watch` restarts. A server with global state behaves differently between the two, and the symptom shows up as "only reproduces in dev".

---

## Step 5 — Self-check

```bash
bash .claude/skills/bun-runtime/scripts/self-check.sh src
tsc --noEmit
```

---

## Step 6 — Closing

1. **Does `tsc --noEmit` run in CI?** If not, that is the first finding.
2. **If the code uses the `Bun` global**, it only runs under the `bun` process — declare that if the library is published.
3. **If it came from Node and does not run**, that is `bun-migrate` — and "it works in Node" is not evidence (`BUN-CORE-05`).
4. **Declare what you did not verify.**

---

## Example

A service that reads `.env`, writes a file and hashes a password: `Bun.file`/`Bun.write` instead of `fs`, env validation at startup, `Bun.password` for the password, and `--watch` rather than `--hot` because the server has global state.

Full case: `.claude/skills/bun-runtime/references/example.md`.

---

## Related

- [Bun - Runtime and APIs](.claude/docs/bun/bun-runtime-and-apis.md) — source of this skill
- [Bun](.claude/docs/bun/bun.md) § 2, § 6
- `bun-workspace` · `bun-migrate` · `bun-test-build` · `bun-test-review` — the family

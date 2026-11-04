---
name: bun-workspace
description: Use when a dependency, the lockfile or a Bun workspace needs to change — "add this package", "align this version across the monorepo", "the CI install fails", "this package's install script does not run", "declare a new workspace", "patch a package", "build the production image". Works through bun install, the lockfile, trustedDependencies, the linker, catalogs, overrides and bun patch by the BUN-PKG-* rules, with eight executable probes and a JSON check of trustedDependencies. Not for application code (bun-runtime), migrating Node code that does not run (not covered here), or bundling and builds.
source: "[Bun - Package Manager](.claude/docs/bun/bun-package-manager.md)"
docs:
  - /oven-sh/bun
tags:
  - skill
  - bun
  - backend
---

# bun-workspace

> **Source of this skill:** [Bun - Package Manager](.claude/docs/bun/bun-package-manager.md), with the [Bun](.claude/docs/bun/bun.md) hub as the router.
> **API surface:** resolve it through Context7 — `/oven-sh/bun`. Signature, option and per-version behavior come from there; the rule and the ID come from the family docs.

---

## When to use

Dependency, lockfile, workspace, install.

| Situation | Go to |
| --- | --- |
| writing application code | `bun-runtime` |
| Node code that does not run | `bun-migrate` |
| test suite and CI gates | `bun-test-review` |
| bundling and builds | [Bun - Bundler and Build](.claude/docs/bun/bun-bundler-and-build.md) |

---

## Minimum loading

| Order | Load |
| --- | --- |
| 1 | [Bun](.claude/docs/bun/bun.md) § 6 — `BUN-PKG-*` |
| 2 | [Bun - Package Manager](.claude/docs/bun/bun-package-manager.md) |

References in this skill:

| File | What for |
| --- | --- |
| `.claude/skills/bun-workspace/references/trusted-dependencies.md` | the rule that breaks the whole build |
| `.claude/skills/bun-workspace/references/lockfile-monorepo-linker.md` | lockfile and CI, monorepo, linker, patch and `bunx` |
| `.claude/skills/bun-workspace/references/self-check.md` | the checklist |
| `.claude/skills/bun-workspace/references/antipatterns.md` | the grid, with IDs |
| `.claude/skills/bun-workspace/references/id-map.md` | the 43 `BUN-CORE/RT/PKG/SYS-*` by satellite and section |
| `.claude/skills/bun-workspace/references/example.md` | worked case |
| `.claude/skills/bun-workspace/scripts/probes.sh` | eight probes, with a **JSON** check of `trustedDependencies` |

---

## Step 1 — The rule that breaks the whole build

> **`trustedDependencies` REPLACES the default list. It does not extend it.**

Declaring one package there **turns off the install scripts of everything else** — `sharp`, `esbuild`, `better-sqlite3`. The symptom **is not an install error**: it is a binary that was never compiled, and the failure shows up at **runtime**, far from the cause (`BUN-PKG-04`).

```bash
bash .claude/skills/bun-workspace/scripts/probes.sh .
```

Probe S1 reads `package.json` **as JSON** and says which known packages from the default list were left out — the check a `grep` does not do properly.

And `BUN-PKG-03`: a PR that adds an entry there **must** carry the output of `bun pm untrusted` in its body. Allowing an install script is a **security decision** — the script runs with the permissions of whoever installs.

---

## Step 2 — Lockfile and CI

`bun ci`, not `bun install` (`BUN-PKG-02`): `install` can update the lockfile in CI; `ci` fails if it diverges. And the Bun version **pinned**, so that local and CI resolve alike.

---

## Step 3 — Monorepo, linker, patch

`.claude/skills/bun-workspace/references/lockfile-monorepo-linker.md`: workspaces, catalogs for a shared version, `overrides` (Bun's key — `resolutions` is Yarn's), `isolated` × `hoisted` linker, and versioned `bun patch`.

---

## Step 4 — Self-check

`.claude/skills/bun-workspace/references/self-check.md`, and the probes above.

---

## Step 5 — Closing

1. **If `trustedDependencies` exists**, confirm nothing from the default list was left out.
2. **If CI uses `bun install`**, swap it for `bun ci`.
3. **If `bunx` runs without `@version`**, what executes is whatever is published at that moment.
4. **Declare what you did not verify.**

---

## Example

A monorepo that added an internal package to `trustedDependencies` and started seeing `sharp` fail at runtime: the default list was replaced, and `sharp`'s install script never ran. The fix is to **re-include it in the same list**, with the output of `bun pm untrusted` in the PR body.

Full case: `.claude/skills/bun-workspace/references/example.md`.

---

## Related

- [Bun - Package Manager](.claude/docs/bun/bun-package-manager.md) — source of this skill
- `bun-runtime` · `bun-migrate` · `bun-test-build` · `bun-test-review` — the family
- [Bun - Bundler and Build](.claude/docs/bun/bun-bundler-and-build.md) — bundling, which stays outside this skill

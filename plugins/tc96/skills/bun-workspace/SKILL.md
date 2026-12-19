---
name: bun-workspace
description: "Changes dependencies, the lockfile and Bun workspaces by the BUN-PKG-* rules: add a package, align versions, CI install, trustedDependencies, linker, catalogs, overrides, patch. Not for application code (bun-runtime) or bundling."
tags:
  - skill
  - bun
  - backend
docs:
  - /oven-sh/bun
  - ../../docs/bun/bun.md
  - ../../docs/bun/bun-package-manager.md
  - ../../docs/bun/bun-bundler-and-build.md
rules:
  - BUN-CORE
  - BUN-PKG
  - BUN-RT
  - BUN-SYS
---

# bun-workspace

Change a dependency, the lockfile or a Bun workspace (add a package, align a version across the monorepo, fix the CI install, declare a workspace, patch a package, build the production image), apply the `BUN-PKG-*` rules, run the probes and report with the rule IDs. The skill points to the rules and does not copy their text. Signatures, options and per-version behavior come from Context7 (`/oven-sh/bun`).

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Bun](../../docs/bun/bun.md) | § 6 the `BUN-PKG-*` rules | step 1 |
| [Bun - Package Manager](../../docs/bun/bun-package-manager.md) | the package manager behind the rules | step 1 |
| [trusted-dependencies.md](references/trusted-dependencies.md) | the rule that breaks the whole build | step 2 |
| [lockfile-monorepo-linker.md](references/lockfile-monorepo-linker.md) | lockfile and CI, monorepo, linker, patch and `bunx` | steps 3 and 4 |
| [self-check.md](references/self-check.md) | the checklist | step 5 |
| [antipatterns.md](references/antipatterns.md) | the grid, with IDs | any step, to name a finding |
| [id-map.md](references/id-map.md) | the 43 `BUN-CORE/RT/PKG/SYS-*` by satellite and section | any step, to find a rule |
| [example.md](references/example.md) | worked case | before the first task |
| `scripts/probes.sh` | eight probes, with a JSON check of `trustedDependencies` | steps 2 and 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `bun install` freeze the lockfile in CI?") | Find the rule by ID in id-map.md and answer from it. Write nothing. |
| Application code | `bun-runtime`. |
| Node code that does not run | `bun-migrate`. |
| Test suite and CI gates | `bun-test-review`. |
| Bundling and builds | [Bun - Bundler and Build](../../docs/bun/bun-bundler-and-build.md); no skill owns them. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Load the rules.** Read [Bun](../../docs/bun/bun.md) § 6, then [Bun - Package Manager](../../docs/bun/bun-package-manager.md).
2. **Check `trustedDependencies`.** Read trusted-dependencies.md (`BUN-PKG-03`, `BUN-PKG-04`), then run the probes from the project root:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" .
   ```

   Probe S1 reads `package.json` as JSON and says which packages of the default list were left out, the check a `grep` does not do properly.
3. **Lockfile and CI.** Use `bun ci`, not `bun install` (`BUN-PKG-02`), and pin the Bun version so that local and CI resolve alike. The rest is in lockfile-monorepo-linker.md.
4. **Monorepo, linker, patch.** Read lockfile-monorepo-linker.md: workspaces, catalogs, `overrides` (Bun's key; `resolutions` is Yarn's), `isolated` × `hoisted`, `bun patch`, `bunx`.
5. **Self-check.** Walk self-check.md and run the probes again.
6. **Close and report.** Report with the rule IDs, then answer in order:
   1. If `trustedDependencies` exists, was anything from the default list left out?
   2. If CI uses `bun install`, swap it for `bun ci`.
   3. If `bunx` runs without `@version`, what executes is whatever is published at that moment.
   4. Declare what you did not verify.

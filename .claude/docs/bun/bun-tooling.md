---
titulo: Bun - Tooling (scripts, CLIs, codegen and executables)
Link: https://bun.com/docs/runtime/shell
tags:
  - bun
  - tooling
  - cli
  - agent-context
source: "Official documentation — https://bun.com/docs (runtime/shell, runtime/child-process, runtime/glob, guides/process/argv, pm/filter, pm/workspaces, runtime/bunfig, compiler, compiler/executables) and the Bun 1.4 release post (https://bun.com/1.4)"
verificado-em: 2026-11-13
---

# Bun - Tooling (scripts, CLIs, codegen and executables)

> Where internal tooling lives in a Bun project · argument parsing and exit codes · `Bun.$` and `Bun.spawn` in a tool · globbing after 1.4 · running scripts across workspaces (`--filter`, `--parallel`, `--sequential`) · codegen with a `--check` mode · single-file executables (`--compile`, `--target`, `--asset`, autoload flags) · how a tooling delivery is measured.
>
> **Does not cover:** `bun install`, the lockfile and `trustedDependencies` ([Bun - Package Manager](bun-package-manager.md)) · files, env and hashing in application code ([Bun - Runtime and APIs](bun-runtime-and-apis.md)) · bundling a web app ([Bun - Bundler and Build](bun-bundler-and-build.md)) · writing the tests themselves ([Bun - Tests](bun-tests.md)).

Entry: [Bun](bun.md)

---

## 0. What was verified, and against what

| Item | Value |
| --- | --- |
| Docs read | bun.com/docs on **2026-11-13**, through the `.md` pages listed in `https://bun.com/docs/llms.txt` |
| Release line | Bun **1.4.4** is `Latest` on GitHub (`gh release list -R oven-sh/bun`, published 2026-10-22). 1.4.0 was published 2026-08-20 |
| Binary checked | `bun --revision` → `1.4.4+38afee6c8`. Every flag cited below was found in that binary's `--help` or run in a probe; the probes are listed in § 10 |
| Older notes | The other notes in this family were verified on 2026-08-15 against **1.3.14**, before 1.4.0. Where they disagree with this note on a 1.4 change, this note wins |

**The docs run ahead of the stable release.** On 2026-11-13, `runtime/bunfig` documents a `[lint]` section and a `bun lint` command, but `bun lint --help` on 1.4.4 answers `error: Script not found "lint"`. A page on bun.com/docs is evidence that a feature exists *somewhere* (canary included), not that the installed binary has it. That is why `BUN-TOOL-01` exists.

**`--help` is not complete either.** `bun build --feature=PROBE` works on 1.4.4 (the probe printed `PROBE on`), yet `--feature` does not appear in `bun build --help`. Absence from `--help` is not proof of absence: run a one-line probe.

**Pages move.** `bundler/executables` answers 404 on 2026-11-13; the content now lives at `compiler/executables`, and `llms.txt` still lists the old path. When a page 404s, look it up in `https://bun.com/sitemap.xml`.

---

## 1. Where tooling lives

Bun does not prescribe a layout for tooling. The table is this pack's default. When the repository already has one, follow the repository.

| The tool is… | Put it in | Run it with |
| --- | --- | --- |
| one file, no dependency of its own, no subcommands | `scripts/<verb>.ts` at the root (or in the package it serves) | a root `package.json` script: `"gen:routes": "bun scripts/gen-routes.ts"` |
| several commands, its own tests, or used by more than one package | a private workspace package: `tools/<name>/` with `package.json` (`"private": true`, `"bin"`), `src/cli.ts`, `src/commands/*.ts`, `test/` | `bun run --filter <name> <script>` or the `bin` it declares |
| something that must run where Bun is not installed (CI image, ops host, a teammate's laptop) | the same package, built with `bun build --compile` into `tools/<name>/dist/` | the binary |

Rules that follow from Bun's behavior, not from taste:

- **A tool package declares every dependency it imports.** New monorepos default to the isolated linker since 1.3.2 (source: 1.4 post, "bun install defaults to the isolated linker for new monorepos"): a package sees only its own dependencies, so a phantom import that worked hoisted fails there.
- **Scripts in automation are called as `bun run <script>`.** A built-in command beats a script of the same name ([Bun - Runtime and APIs](bun-runtime-and-apis.md) § 2). Never name a script `build`, `test`, `fmt`, `lint`, `create`, `x` or `pm` and call it as `bun <name>`.

---

## 2. Arguments, output and exit codes

Source: [guides/process/argv](https://bun.com/docs/guides/process/argv).

`Bun.argv` holds `[bun, script, ...args]`. `parseArgs` from `util` parses it, with no dependency:

```ts
import { parseArgs } from "util";

const { values, positionals } = parseArgs({
  args: Bun.argv.slice(2),
  options: {
    check: { type: "boolean" },
    out: { type: "string" },
    help: { type: "boolean", short: "h" },
  },
  strict: true, // an unknown flag throws instead of being ignored
  allowPositionals: true,
});
```

The contract of a tool is its exit code and its output, so both are fixed up front:

| Situation | Exit | Stream |
| --- | --- | --- |
| success, or `--help` | `0` | result on stdout |
| `--check` found work to do (stale codegen, unformatted file) | `1` | what is stale, on stderr |
| bad usage (unknown flag, missing argument) | `2` | the usage line, on stderr |
| a step failed (subprocess, I/O) | non-zero, the step's own code when it has one | the failing command and its stderr |

`1` for "check failed" follows `bun fmt --check` ("Exit with 1 if a file needs formatting", `bun fmt --help` on 1.4.4). `2` for bad usage follows the bunfig linter ("exits with code `2` on an unknown key") and the long-standing shell convention. Machine-readable output, when there is one, goes behind `--json` on stdout, with logs on stderr, so `tool --json | jq` never breaks.

---

## 3. Running other programs: `Bun.$` and `Bun.spawn`

Source: [runtime/shell](https://bun.com/docs/runtime/shell), [runtime/child-process](https://bun.com/docs/runtime/child-process).

- **A non-zero exit throws.** `await $\`cmd\`` rejects with a `ShellError` carrying `exitCode`, `stdout` and `stderr`. `.nothrow()` turns that off, and from then on the caller must read `exitCode` itself.
- **Interpolation is not injection, but it is still argument injection.** Each `${value}` becomes one literal argument, so `; rm -rf /` stays text. The program receiving it still parses it: the docs' own example is `git ls-remote origin ${branch}` with `branch = "--upload-pack=…"`. Validate inputs, and put `--` before user-supplied positionals when the program supports it.
- **`bash -c` drops every protection.** The string handed to a new shell is parsed by that shell.
- **Globs since 1.4 expand only when written in the template.** `*`, `**` and braces expand only when written literally. A pattern that arrives through `${}`, a variable, command substitution or quotes is literal, and `?`, `[...]` and a leading `!` are literal everywhere (source: 1.4 post, "Bun.$ now globs only patterns written in the template itself"). A computed pattern goes through `new Bun.Glob(pattern).scan(...)` ([runtime/glob](https://bun.com/docs/runtime/glob)).
- **`Bun.spawn` when you need the process, `$` when you need the result.** Streaming output, a PTY (`terminal:` option, 1.4), IPC or a cgroup (`cgroup:`, Linux) are `Bun.spawn`. A command whose text or JSON you read once is `$`.

---

## 4. Running across workspaces

Source: [pm/filter](https://bun.com/docs/pm/filter), 1.4 post ("bun run --parallel").

```bash
bun run --filter '*' build                      # every workspace that has `build`, in dependency order
bun run --filter 'web...' build                 # web and everything it depends on
bun run --parallel --filter '*' build lint      # concurrently, output prefixed `pkg:script |`
bun run --sequential --workspaces build         # one at a time, same prefixed output
bun run --parallel --no-exit-on-error --filter '*' test
bun run --workspaces --if-present typecheck     # skip packages without the script
```

- With `--filter`, Bun starts a package's script only after the scripts of the workspace packages it depends on have finished (§ "Dependency Order").
- If no selected package has the script, `bun run` exits with an error. `--if-present` makes it exit 0.
- `--parallel` / `--sequential` replace `npm-run-all` and `concurrently` (the post's own wording). Adding either package is a regression.

---

## 5. Codegen

Bun has no codegen framework. These are the properties a generator must prove, each with the command that proves it:

| Property | Proven by |
| --- | --- |
| **Deterministic:** same input, same bytes | run it twice, then `git diff --exit-code -- <outputs>` exits 0 |
| **Checkable in CI:** `--check` writes nothing and exits 1 when the output is stale | `tool --check` exits 0 on a fresh tree, then 1 after editing a source |
| **Marked:** every generated file starts with a header that names the generator and the command to regenerate | `rg --files-without-match '^// @generated' <outputs>` prints nothing |
| **Not hand-edited:** generated files are excluded from formatters and linters | the ignore entry exists in the formatter's config |

`Bun.build({ files: { … } })` bundles from in-memory sources (1.4 post, "In-memory files in Bun.build()"), which helps when the generator's output must itself be bundled. Compile-time flags come from `feature("FLAG")` in `bun:bundle` with `--feature=FLAG` (1.4 post; works on 1.4.4 although `bun build --help` does not list it).

---

## 6. Single-file executables

Source: [compiler](https://bun.com/docs/compiler), [compiler/executables](https://bun.com/docs/compiler/executables), 1.4 post.

```bash
bun build ./src/cli.ts --compile --minify --sourcemap \
  --define BUILD_VERSION='"1.2.3"' \
  --no-compile-autoload-dotenv --no-compile-autoload-bunfig \
  --outfile dist/mytool
bun build ./src/cli.ts --compile --target=bun-linux-x64-musl --outfile dist/mytool-linux-x64-musl
```

- **Targets:** `bun-linux-x64`, `bun-linux-arm64`, `bun-linux-x64-musl`, `bun-linux-arm64-musl`, `bun-darwin-x64`, `bun-darwin-arm64`, `bun-windows-x64`, `bun-windows-arm64`.
- **Runtime config autoload:** since 1.3.4 a compiled binary no longer reads `tsconfig.json` or `package.json` from the directory it runs in. It **still** reads `.env` and `bunfig.toml` there by default. An ops binary runs in directories nobody controls, so turn both off unless the tool is meant to read them (`--no-compile-autoload-dotenv`, `--no-compile-autoload-bunfig`).
- **Embedded files:** `--asset <path>` embeds a file or directory, found at runtime through `path.join(import.meta.dir, …)` (1.4).
- **Startup:** `--bytecode` moves parsing to build time. `--bytecode --format=esm` requires `--compile` (1.4). `--bytecode-order` is profile-guided layout.
- **`bun compile` (`--aot`) is experimental** (the `compiler` page's own table). A delivery uses `bun build --compile` unless the person asks for AoT.
- **Version string:** inject it with `--define`, so `mytool --version` prints what was built.
- **Size baseline:** the runtime is inside the binary. A two-line program compiled on 1.4.4 for linux-x64 with `--minify` is **109,123,760 bytes** (`stat -c %s`). Report a tool's size against that floor, not against zero.

---

## 7. Prefer what the binary already ships

Built in since 1.4 or earlier (1.4 post, "Also built in"), so a tool does not add a package for them: `Bun.Glob`, `Bun.TOML` (with `stringify`), `Bun.JSONC`, `Bun.JSON5`, `Bun.JSONL`, `Bun.YAML`, `Bun.XML`, `Bun.Archive` (tar), `Bun.stringWidth` / `Bun.wrapAnsi` / `Bun.sliceAnsi`, `Bun.Terminal` (PTY), `Bun.cron`, `bun fmt`, `bun pm licenses --json`, `bun pm diff`. All of them exist on 1.4.4: each global was checked with `typeof` and `bun fmt`, `bun pm licenses` and `bun pm diff` with `--help` (§ 10). On another version, check again (`BUN-TOOL-01`).

Env in tooling: `--no-env-file` (or `env = false` in `bunfig.toml`) stops the automatic `.env` load (1.4 post, "Dev tooling"). A tool that runs in CI states which environment variables it reads, and reads nothing else by accident.

---

## 8. Measuring a delivery

A tooling delivery is a claim that something now takes fewer steps, less time, or fails earlier. Each claim needs the command that measured it:

| Metric | Command | Report |
| --- | --- | --- |
| it works | the acceptance commands, written **before** building | each command, exit code, the relevant output line |
| tests | `bun test <tool dir>` | pass / fail / skip counts |
| types | `bunx tsc --noEmit -p <tool dir>` | exit code, error count |
| wall time | `hyperfine --warmup 2 --runs 10 '<cmd>'` when installed; otherwise 10 runs of `/usr/bin/time -f %e <cmd>` | median and min–max, with the run count |
| binary size | `stat -c %s dist/<tool>` | bytes, per target |
| determinism | run twice + `git diff --exit-code` | exit code |
| dependencies | `git diff -- '**/package.json'` | added and removed packages, each with its reason |
| manual steps replaced | the old procedure vs the new command | step count before and after |

A number without its command, run count and Bun revision is not a measurement. Before vs after needs the same machine and the same input. When there is no "before" (a new tool), say so instead of inventing a baseline.

---

## 9. Rules

| ID | Rule |
| --- | --- |
| `BUN-TOOL-01` | A Bun flag, command or API **MUST** be proven on the installed binary before a tool depends on it: listed in `bun <cmd> --help`, or exercised by a one-line probe. A bun.com/docs page alone is **NEVER** proof, because the docs can describe canary features. A flag missing from `--help` is **NEVER** proof of absence (`--feature` works on 1.4.4 and is not listed). |
| `BUN-TOOL-02` | Every delivery **MUST** record `bun --revision`, and the date and URL of each doc page its decisions rely on. |
| `BUN-TOOL-03` | A CLI **MUST** parse arguments with `strict: true` (or an equivalent that rejects unknown flags) and exit `2` on bad usage, `0` on `--help`. |
| `BUN-TOOL-04` | A tool **MUST** exit non-zero when any step it ran failed. `.nothrow()` is allowed **only** where the next line reads `exitCode`. |
| `BUN-TOOL-05` | A value from outside the tool (argument, env, file) passed to an external program **MUST** be validated, and **NEVER** reach `bash -c` or `sh -c`. |
| `BUN-TOOL-06` | A computed glob **MUST** go through `Bun.Glob`. Since 1.4, `Bun.$` treats an interpolated pattern as literal. |
| `BUN-TOOL-07` | Fan-out across workspaces **MUST** use `bun run --filter` / `--workspaces` with `--parallel` or `--sequential`. `npm-run-all`, `concurrently`, `lerna run` and hand-written loops over `packages/*` are **NEVER** added for that. |
| `BUN-TOOL-08` | A generator **MUST** be deterministic, mark its outputs, and offer `--check` (no writes, exit `1` when stale) for CI. |
| `BUN-TOOL-09` | A compiled tool **MUST** state its targets and its autoload policy. `.env` and `bunfig.toml` autoload is turned off unless the tool's purpose needs it. |
| `BUN-TOOL-10` | `bun compile` / `--aot` is **NEVER** the default. It is experimental and builds only for the host platform. |
| `BUN-TOOL-11` | A new dependency **MUST** be justified against § 7 and declared in the package that imports it. |
| `BUN-TOOL-12` | Tool tests **MUST** cover the CLI as a process (spawn the entry, assert exit code and stdout/stderr) in addition to unit tests of the pure functions. |
| `BUN-TOOL-13` | A measurement **MUST** carry its command, run count and Bun revision. An unmeasured claim goes under "Not verified". |
| `BUN-TOOL-14` | When the project pins a Bun version (`.bun-version`, `packageManager`, `engines.bun`, the CI's setup step) that differs from the installed one, the tool's acceptance commands **MUST** also pass on the pinned version, run with `bunx bun@<pinned>`. The mismatch is reported as a finding. |

---

## 10. Probes run for this note (2026-11-13, Bun 1.4.4+38afee6c8, linux-x64)

| Claim | Probe | Result |
| --- | --- | --- |
| `bun lint` is documented but not shipped | `bun lint --help` | `error: Script not found "lint"` |
| `bun fmt --check` exits 1 on unformatted files | `bun fmt --help` | flag listed with that wording |
| `--parallel`, `--sequential`, `--no-exit-on-error`, `--if-present`, `--workspaces`, `--filter`, `--no-orphans`, `--no-env-file` exist | `bun run --help` | all listed |
| test flags `--parallel`, `--isolate`, `--shard`, `--timings`, `--changed`, `--retry` exist | `bun test --help` | all listed |
| `--compile`, `--asset`, `--bytecode`, `--bytecode-order`, the four `--compile-autoload-*` pairs, `--metafile-md` exist | `bun build --help` | all listed |
| `--feature` works | `bun build --feature=PROBE flag.ts` then run | `PROBE on` |
| compiled binary with autoload off runs | `bun build flag.ts --compile --minify --define … --no-compile-autoload-dotenv --no-compile-autoload-bunfig` | exit 0, 109,123,760 bytes |
| interpolated glob is literal; template glob expands | `` $`echo ${"*.ts"}` `` vs `` $`echo *.ts` `` | `"*.ts"` vs `"probe.ts"` |
| non-zero exit throws | `` $`sh -c "exit 3"` `` | `ShellError`, `exitCode` 3 |
| `parseArgs` strict rejects unknown flags | `parseArgs({ args: ["--nope"], strict: true })` | `ERR_PARSE_ARGS_UNKNOWN_OPTION` |
| § 7 built-ins exist | `typeof Bun.Glob`, `Bun.TOML.stringify`, `Bun.JSONC`, `Bun.JSON5`, `Bun.JSONL`, `Bun.YAML`, `Bun.XML`, `Bun.Archive`, `Bun.stringWidth`, `Bun.wrapAnsi`, `Bun.sliceAnsi`, `Bun.Terminal`, `Bun.cron` | all defined |
| `bun pm diff`, `bun pm licenses` exist | `bun pm` | both listed |
| a pinned older Bun runs without touching the global one | `bunx bun@1.3.5 --revision` | `1.3.5+1e86cebd7` (downloaded into the cache) |

Not run: cross-compilation to non-host targets (it downloads a runtime per target), `--asset`, `--bytecode`, `Bun.Terminal` and `Bun.cron` behavior beyond their existence.

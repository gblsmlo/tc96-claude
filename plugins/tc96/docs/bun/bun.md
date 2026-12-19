---
titulo: Bun
description: "Single reference for Bun outside the test runner: mental model, decision trees, runtime and APIs, package manager, bundler and --compile, Bun Shell, FFI, Node compatibility, containers, and the BUN-CORE, BUN-RT, BUN-PKG, BUN-BUILD and BUN-SYS rules."
defines: [BUN-CORE, BUN-RT, BUN-PKG, BUN-BUILD, BUN-SYS, BUN-HTTP, BUN-DATA]
tags:
  - bun
  - reference
  - agent-context
verificado-em: 2026-12-19
docs:
  - https://bun.com/docs/runtime
  - https://bun.com/docs/runtime/module-resolution
  - https://bun.com/docs/runtime/jsx
  - https://bun.com/docs/runtime/auto-install
  - https://bun.com/docs/runtime/watch-mode
  - https://bun.com/docs/runtime/file-io
  - https://bun.com/docs/runtime/streams
  - https://bun.com/docs/runtime/environment-variables
  - https://bun.com/docs/runtime/child-process
  - https://bun.com/docs/runtime/hashing
  - https://bun.com/docs/runtime/utils
  - https://bun.com/docs/runtime/bunfig
  - https://bun.com/docs/runtime/check
  - https://bun.com/docs/runtime/globals
  - https://bun.com/docs/runtime/bun-apis
  - https://bun.com/docs/runtime/web-apis
  - https://bun.com/docs/runtime/plugins
  - https://bun.com/docs/runtime/shell
  - https://bun.com/docs/runtime/ffi
  - https://bun.com/docs/runtime/c-compiler
  - https://bun.com/docs/runtime/node-api
  - https://bun.com/docs/runtime/workers
  - https://bun.com/docs/runtime/nodejs-compat
  - https://bun.com/docs/typescript
  - https://bun.com/docs/typescript-6
  - https://bun.com/docs/test/runtime-behavior
  - https://bun.com/docs/pm/cli/install
  - https://bun.com/docs/pm/lockfile
  - https://bun.com/docs/pm/lifecycle
  - https://bun.com/docs/pm/cli/pm
  - https://bun.com/docs/pm/isolated-installs
  - https://bun.com/docs/pm/global-store
  - https://bun.com/docs/pm/workspaces
  - https://bun.com/docs/guides/install/workspaces
  - https://bun.com/docs/pm/catalogs
  - https://bun.com/docs/pm/filter
  - https://bun.com/docs/pm/overrides
  - https://bun.com/docs/pm/cli/patch
  - https://bun.com/docs/pm/cli/outdated
  - https://bun.com/docs/pm/cli/why
  - https://bun.com/docs/pm/cli/audit
  - https://bun.com/docs/pm/cli/prune
  - https://bun.com/docs/pm/bunx
  - https://bun.com/docs/pm/security-scanner-api
  - https://bun.com/docs/guides/runtime/cicd
  - https://bun.com/docs/bundler
  - https://bun.com/docs/bundler/loaders
  - https://bun.com/docs/bundler/plugins
  - https://bun.com/docs/bundler/fullstack
  - https://bun.com/docs/bundler/hot-reloading
  - https://bun.com/docs/bundler/html-static
  - https://bun.com/docs/bundler/macros
  - https://bun.com/docs/compiler/executables
  - https://bun.com/docs/guides/ecosystem/vite
  - https://bun.com/docs/guides/ecosystem/react
  - https://bun.com/docs/guides/ecosystem/docker
  - https://bun.com/docs/guides/process/os-signals
---

# Bun

Docs verified on bun.com on **2026-12-19**, against **Bun 1.5.0** (`npm view bun version` and `bun --version`). The test runner lives in [Bun Test](bun-test.md). See [§ 32](#32-verification-notes) for what the verification changed.

## Contents

1. [How to use this doc](#1-how-to-use-this-doc)
2. [Mental model](#2-mental-model)
3. [Import and execution boundaries](#3-import-and-execution-boundaries)
4. [API map](#4-api-map)
5. [Decision trees](#5-decision-trees)
6. [Running code](#6-running-code)
7. [Modules, TypeScript and JSX](#7-modules-typescript-and-jsx)
8. [Reading and writing files](#8-reading-and-writing-files)
9. [Environment variables](#9-environment-variables)
10. [Processes](#10-processes)
11. [Hashing and passwords](#11-hashing-and-passwords)
12. [Utilities](#12-utilities)
13. [bunfig.toml](#13-bunfigtoml)
14. [Install and CI](#14-install-and-ci)
15. [Lifecycle scripts and trustedDependencies](#15-lifecycle-scripts-and-trusteddependencies)
16. [node_modules layout](#16-node_modules-layout)
17. [Workspaces and catalogs](#17-workspaces-and-catalogs)
18. [Overrides, patches and inspection](#18-overrides-patches-and-inspection)
19. [Bundling](#19-bundling)
20. [Dev server, HMR and fullstack builds](#20-dev-server-hmr-and-fullstack-builds)
21. [Single executable](#21-single-executable)
22. [Macros](#22-macros)
23. [Bun or Vite](#23-bun-or-vite)
24. [Bun Shell](#24-bun-shell)
25. [FFI and Workers](#25-ffi-and-workers)
26. [Node.js compatibility](#26-nodejs-compatibility)
27. [Containers and graceful shutdown](#27-containers-and-graceful-shutdown)
28. [Rules](#28-rules)
29. [Antipatterns](#29-antipatterns)
30. [Skill contract](#30-skill-contract)
31. [Bridges to the stack](#31-bridges-to-the-stack)
32. [Verification notes](#32-verification-notes)

---

## 1. How to use this doc

### For a human

- Read § 2 once: it explains why Bun does not behave like "faster Node".
- Use § 4 as the index, § 3 when an import fails, § 5 when two APIs look equally right.
- Each topic (§ 6 to § 27) opens with an **I need → API** table, then a runnable example, then the rule IDs that apply, then the official page.
- The rules themselves, with their full text, are in § 28.

### For a coding agent

| Step | Load | When |
| --- | --- | --- |
| 1 | § 2, § 3, § 5, § 28 | Every task that involves Bun |
| 2 | The topic section that § 4 names | The task touches a concrete API |
| 3 | § 26 | Porting code from Node.js |
| 4 | [Bun Test](bun-test.md) | Writing or fixing a test |

### Conventions and vocabulary

All examples are TypeScript. Bun executes `.ts` and `.tsx` directly, so the examples run as written.

| Term | Meaning in this doc |
| --- | --- |
| **Bun runtime** | the process started by `bun`, where the `Bun` global and the `bun:*` modules exist |
| **`Bun` global** | the `Bun` object, available without import; absent in Node.js and in the browser |
| **in-flight transpilation** | Bun converts TS/JSX to JS on every file load, before executing; nothing is written to disk |
| **hoisted × isolated** | the two `node_modules` layout strategies (`--linker`); the second is pnpm's model |
| **phantom dependency** | a package that can be imported without being declared in `package.json`, a side effect of the hoisted layout |
| **lifecycle script** | `preinstall`/`postinstall`/etc. declared by a dependency, executed by the package manager |
| **soft reload** | the `--hot` reload: re-evaluates modules without restarting the process, preserving `globalThis` |
| **hard restart** | the `--watch` reload: kills and restarts the process with the same arguments |
| **preload** | a module loaded before any other (`--preload`, `[test] preload`) |
| **🟢 / 🟡 / 🔴** | the Node compatibility legend, defined in § 26 |

---

## 2. Mental model

Five statements. Almost every mistake an agent makes in Bun violates one of them.

1. **`bun` is several tools in one binary, and that changes the workflow, not only the speed.** Runtime, package manager, test runner and bundler are the same executable; the current docs add a type checker (`bun check`), a linter (`bun lint`) and a formatter (`bun fmt`). The consequence is that a Bun project has no `jest.config`, `ts-node`, `nodemon` or `dotenv`, and adding one needs a reason (`BUN-CORE-03`). The bundler is the honest exception: for a React SPA in production the plugin ecosystem still belongs to Vite, and Bun's fullstack dev server is declared *work in progress* by the docs (§ 23).
2. **The `Bun` global needs no import, and for that reason it does not exist outside Bun.** `Bun.file`, `Bun.serve`, `Bun.spawn` and `Bun.password` are on `globalThis`. The same file run with `node` breaks with `ReferenceError` (`BUN-CORE-01`). Library code meant for both runtimes uses `node:*`; application code may couple to Bun on purpose.
3. **TypeScript and JSX are executed, not type checked.** `bun index.tsx` runs. Bun reads `tsconfig.json` for the JSX transform and `paths`, and no type error stops execution. Type checking is a separate, explicit step: `bun check` (or the `--check` flag on `bun`, `bun test` and `bun build`), or `tsc --noEmit` (`BUN-CORE-02`).
4. **Node.js compatibility is a goal with a published per-module status, measured against Node.js v26.** Most modules are 🟢; several are 🟡 with named gaps (`node:tls` without OCSP stapling, `node:worker_threads` ignoring `resourceLimits`, `node:perf_hooks` returning zeros from `eventLoopUtilization()`); `node:sea` is 🔴. "Works in Node" is not evidence; the compatibility page is (`BUN-CORE-05`).
5. **ESM and CJS coexist in the same file, with one exception.** `import` and `require` work side by side, and `require()` accepts `.ts`, `.tsx` and `.mjs`. The break: `require()` of a module with **top-level `await`**, because `require` is synchronous (`BUN-CORE-04`).

> **Corollary:** when something does not run in Bun, ask first: *is this a Bun global in a `node` process, a `node:*` API marked 🟡, or `require()` of a module with top-level await?* The three cover most cases. See § 5.

Reference: https://bun.com/docs/runtime · https://bun.com/docs/runtime/check · https://bun.com/docs/runtime/nodejs-compat · https://bun.com/docs/runtime/module-resolution

---

## 3. Import and execution boundaries

| Origin | How it is obtained | Contains | Exists outside Bun? |
| --- | --- | --- | --- |
| `Bun` global | nothing (already global) | `Bun.file`, `Bun.write`, `Bun.serve`, `Bun.spawn`, `Bun.password`, `Bun.build`, `Bun.env`, utilities | **No** |
| `import { … } from "bun"` | named import | the same APIs, importable (`$`, `serve`, `file`, `randomUUIDv7`, …) | **No** |
| `bun:test` | `import { test, expect } from "bun:test"` | runner, `expect`, `mock`, `spyOn`, `jest`, `vi` — see [Bun Test](bun-test.md) | **No** |
| `bun:sqlite` | `import { Database } from "bun:sqlite"` | native SQLite driver | **No** |
| `bun:ffi` | `import { dlopen } from "bun:ffi"` | calling native libraries | **No** |
| `node:*` | `import { readdir } from "node:fs/promises"` | reimplemented Node.js surface | Yes |
| Web globals | nothing | `fetch`, `Request`, `Response`, `Headers`, `URL`, `Blob`, `ReadableStream`, `AbortController`, `crypto`, `WebSocket`, `structuredClone` | Yes (modern browser/Node) |
| Node globals | nothing | `process`, `Buffer`, `__dirname`, `__filename`, `require`, `module`, `global` | Yes |
| `import.meta` | language | `.dir`, `.file`, `.path`, `.url`, `.main`, `.env`, `.resolve()`, and the aliases `.dirname`/`.filename` | Partial (names differ) |

Three consequences that show up in generated code:

- **`bun:test` exists inside `bun test`.** Importing it from an application file and running it with `bun run` fails.
- **`Bun.env`, `process.env` and `import.meta.env` are the same object** under `bun run`; the docs call the last two aliases of `process.env`. Coming from Vite, `import.meta.env` is another object (§ 9).
- **Types come from `@types/bun`.** `bun add -d @types/bun`. On TypeScript 6.0+, `"types": ["bun"]` in `compilerOptions` is also required, because a package in `node_modules/@types` counts only if `types` lists it.

Reference: https://bun.com/docs/runtime/bun-apis · https://bun.com/docs/runtime/globals · https://bun.com/docs/runtime/web-apis · https://bun.com/docs/typescript

---

## 4. API map

A routing index, not an allow-list: an API absent from here means "not verified in this doc", not "does not exist". One row per unit a task asks for on its own. When an API is added to a topic section, add its row here.

**Container and Docker image** have two legitimate routes: § 27 (`oven/bun` image with `node_modules`) and § 21 (`--compile`, a single binary without `node_modules`).

**Outside this map:** TCP/UDP/DNS (`Bun.listen`, `Bun.connect`, `Bun.udpSocket`, `Bun.dns`), `HTMLRewriter`, `Bun.Image`, `Bun.WebView`, `Bun.Transpiler`, `Bun.FileSystemRouter`, `Bun.CSRF`, `Bun.secrets`, `Bun.cron`, Node-API, the `Bun.TOML`/`Bun.XML`/`Bun.markdown`/JSON5/JSONL parsers, `Bun.Glob`, `Bun.semver`, `Bun.color`, `Bun.Archive`, `bun:jsc`, `bun lint`, `bun fmt`.

### Execution and runtime

| API / command | What it is for | Section |
| --- | --- | --- |
| `bun run <file>` / `bun <file>` | Execute `.js`, `.ts`, `.jsx`, `.tsx` without a build | § 6 |
| `bun run <script>` | Run a `package.json` script | § 6 |
| `bun --watch` / `bun --hot` | Hard restart × soft reload | § 6 |
| `bun --bun` | Force the Bun runtime on a CLI with a `node` shebang | § 6 |
| `--preload` (`-r`, `--require`, `--import`) | Load a module before everything else | § 6 |
| `--no-install` | Turn off auto-install at runtime | § 7 |
| `bun check`, `--check` | Type check (alone, or before run/test/build) | § 7 |
| Module resolution, `paths`, JSX | How imports and JSX are resolved | § 7 |
| `import.meta.*` | Path, URL, entrypoint and resolution of the current module | § 7 |
| `using` / `await using` | Scope-bound disposal | § 7 |
| `bunfig.toml` | Runtime, install and test configuration | § 13 |

### Files, env and processes

| API | What it is for | Section |
| --- | --- | --- |
| `Bun.file(path)` | Lazy reference to a file, with the `Blob` interface | § 8 |
| `Bun.write(dest, data)` | Multi-purpose write (string, Blob, `Response`, TypedArray, `BunFile`) | § 8 |
| `file.writer()` → `FileSink` | Incremental, buffered writing | § 8 |
| `Bun.stdin` / `stdout` / `stderr` | Standard streams as `BunFile` | § 8 |
| `node:fs` | Directories, permissions, append — what `Bun.file` does not cover | § 8 |
| `.env` loading | Automatic, with precedence order and expansion | § 9 |
| `Bun.spawn` / `Bun.spawnSync` | Subprocesses, asynchronous × blocking | § 10 |
| `Bun.$` (Bun Shell) | Cross-platform shell commands with automatic escaping | § 24 |

### Hashing, passwords and utilities

| API | What it is for | Section |
| --- | --- | --- |
| `Bun.password.hash` / `.verify` | Argon2 (default) and bcrypt, with embedded salt | § 11 |
| `Bun.CryptoHasher` | Incremental cryptographic hash (sha256, blake2b, …) | § 11 |
| `Bun.hash.*` | **Non-cryptographic** hash (wyhash, xxHash, crc32, …) | § 11 |
| `Bun.version`, `Bun.revision`, `Bun.main` | Identity of the runtime and of the entrypoint | § 12 |
| `Bun.which`, `Bun.sleep`, `Bun.peek`, `Bun.deepEquals`, `Bun.escapeHTML` | Utilities that show up in real code | § 12 |
| `Bun.randomUUIDv7()` | Monotonic, sortable UUID v7 | § 12 |
| `Bun.gzipSync` / `deflateSync` / `zstdCompress` and inverses | Synchronous and asynchronous compression | § 12 |
| `Bun.readableStreamTo*` | Collect a `ReadableStream` into text, JSON, bytes, `Blob`, `FormData` | § 12 |

### Package manager

| Command | What it is for | Section |
| --- | --- | --- |
| `bun install`, `bun add`, `bun remove`, `bun update` | Dependency cycle | § 14 |
| `bun ci` / `--frozen-lockfile` | Reproducible installation in CI | § 14 |
| `bun.lock` | Text lockfile (default since Bun 1.2) | § 14 |
| `trustedDependencies`, `bun pm trust`/`untrusted` | Security model for lifecycle scripts | § 15 |
| `minimumReleaseAge` | Skip versions published too recently | § 15 |
| `--linker hoisted` / `isolated` | `node_modules` layout | § 16 |
| `workspaces`, `catalog:`, `--filter` | Monorepo | § 17 |
| `overrides` / `resolutions`, `bun patch` | Control over transitive dependencies | § 18 |
| `bun outdated`, `bun why`, `bun audit`, `bun pm` | Inspection and auditing | § 18 |
| `bun x` / `bunx` | Run a package binary without installing | § 18 |

### Test runner

Everything about `bun test` — discovery, `bunfig.toml [test]`, matchers, snapshots, mocks, time, lifecycle, isolation, DOM, coverage and CI — and the `BUN-TEST-*` family live in [Bun Test](bun-test.md).

### HTTP server

| API | What it is for | Section |
| --- | --- | --- |
| `Bun.serve(options)` | Starts the server; returns the `server` object | `Bun - HTTP e Servidor` § 1 |
| `routes` | Native routing by path and method, with params typed from the key literal | `Bun - HTTP e Servidor` § 2 |
| Handler `(req, server)` | Route signature — the 2nd argument carries `timeout`, `upgrade`, `publish`, `requestIP` | `Bun - HTTP e Servidor` § 2 |
| `fetch(req, server)` | Fallback for what `routes` does not match | `Bun - HTTP e Servidor` § 2 |
| `new Response(Bun.file(p))` | Serve a file with `Range`, `ETag`, `304` and `sendfile(2)` | `Bun - HTTP e Servidor` § 3 |
| `server.timeout(req, s)` | Turns off the `idleTimeout` per request — required in streaming and SSE | `Bun - HTTP e Servidor` § 3 |
| `idleTimeout` | Default 10 s, counts **during** the response; max. 255 | `Bun - HTTP e Servidor` § 3 |
| `req.cookies` (`CookieMap`) | Read and write cookies; applies `Set-Cookie` on its own, inside `routes` | `Bun - HTTP e Servidor` § 4 |
| `server.upgrade(req, { data })` | Upgrade to WebSocket; per-connection state goes in `ws.data` | `Bun - HTTP e Servidor` § 5 |
| `websocket: { message, open, close }` | Single handler per server | `Bun - HTTP e Servidor` § 5 |
| `ws.publish` / `server.publish` | Pub/sub by topic (`publishToSelf` is `false`) | `Bun - HTTP e Servidor` § 5 |
| `error(err)` | Server error handler | `Bun - HTTP e Servidor` § 6 |
| `development` | Accepts a boolean **and an object** — off in production | `Bun - HTTP e Servidor` § 6 |
| `server.reload()`, `.stop()`, `.requestIP()` | Lifecycle and binding | `Bun - HTTP e Servidor` § 6 |
| `tls`, `unix`, `reusePort`, `hostname`, `port` | Binding and transport options | `Bun - HTTP e Servidor` § 6 |
| **What does not exist natively** | middleware, typed validation, typed client, CORS | `Bun - HTTP e Servidor` § 7 · `Backend no runtime Bun` |

### Bundler and build

| API / flag | What it is for | Section |
| --- | --- | --- |
| `Bun.build(config)` / `bun build` | API × CLI of the same engine | § 19 |
| `target` (`browser`/`bun`/`node`), `format` | Decides resolution, globals and polyfill | § 19 |
| `external`, `packages`, `splitting` | What leaves the bundle | § 19 |
| `minify`, `sourcemap`, `loader`, `define`, `env`, `bytecode` | Output and build-time substitution | § 19 |
| `Bun.plugin`, `onResolve`, `onLoad` | Plugins, same API for runtime and bundler | § 19 |
| `.html` import · `import.meta.hot` | Dev server and HMR — declared *work in progress* | § 20 |
| `--compile`, `--target=bun-<os>-<arch>`, `--bytecode` | Single executable | § 21 |
| `with { type: "macro" }` | Build-time execution, result inlined | § 22 |
| **Bun × Vite** | Tie-breaking criterion for a React SPA | § 23 |

### Data and persistence

| API | What it is for | Section |
| --- | --- | --- |
| `new Database(path, { strict, safeIntegers })` | Embedded, synchronous SQLite | `Bun - Dados e Persistência` § 2 |
| `db.query()` × `db.prepare()` | Cached (20 entries) × not cached | `Bun - Dados e Persistência` § 2 |
| `.get()`, `.all()`, `.run()`, `.iterate()`, `.values()` | Executors — `.get()` returns `null`, not `undefined` | `Bun - Dados e Persistência` § 2 |
| Parameter (`$name`, `?`, `${}` in the tag) | **The defense against SQL injection** | `Bun - Dados e Persistência` § 3 |
| `db.transaction(fn)` · `sql.begin(fn)` | Transaction — in `begin`, use the `tx` received | `Bun - Dados e Persistência` § 4 |
| `PRAGMA journal_mode = WAL` | Read concurrency in SQLite | `Bun - Dados e Persistência` § 4 |
| `Bun.sql` (tagged template) | **PostgreSQL, MySQL and SQLite** — the adapter comes from the URL format | `Bun - Dados e Persistência` § 5 |
| `sql.reserve()`, `sql.unsafe()`, `sql.file()`, `ssl` | Pool, escape hatch, script, TLS (default `"disable"`) | `Bun - Dados e Persistência` § 5 |
| `POSTGRES_URL` / `DATABASE_URL` / `PGSSLMODE` … | Connection variables, by name and precedence | `Bun - Dados e Persistência` § 5 |
| Redis client · `S3Client` / `Bun.s3` + presign | The other two embedded clients | `Bun - Dados e Persistência` § 6 |
| **Schema migration** | **Bun has none.** It is yours or an external tool's | `Bun - Dados e Persistência` § 8 |

### Shell, native and compatibility

| API | What it is for | Section |
| --- | --- | --- |
| `Bun.$` | Cross-platform shell, interpolation escaped by default | § 24 |
| `.text()`, `.json()`, `.lines()`, `.quiet()`, `.nothrow()`, `.cwd()`, `.env()` | Surface of `$` | § 24 |
| `bun:ffi` — `dlopen`, `cc`, `JSCallback` | Native libraries — **experimental** | § 25 |
| `Worker` | Real parallelism — **experimental** | § 25 |
| **`node:*` compatibility matrix** | Where compatibility ends; 🟢/🟡/🔴 legend | § 26 |
| `oven/bun` image, `USER bun`, `--no-env-file` | Container deploy | § 27 |
| `SIGTERM` + `server.stop()` + `process.exit()` | Graceful shutdown — both halves | § 27 |
| `--smol` | Increases GC frequency; it is **not** "container mode" | § 27 |

---

## 5. Decision trees

They map **symptom → correct API**, where code generated for Bun errs the most: almost every task has two plausible answers, Node's and Bun's.

### I need to read or write a file. Which API?

The deciding question is **whether the operation is about a file's content or about the file system**.

```
Is it about a file's CONTENT?
├── NO (mkdir, readdir, rm, stat, chmod, watch, symlink)
│   └── node:fs / node:fs/promises — there is no Bun.* equivalent   (BUN-RT-01)
│
└── YES
    ├── READ
    │   ├── whole, once   → Bun.file(path).text() | .json() | .bytes() | .arrayBuffer()
    │   ├── in chunks     → Bun.file(path).stream() → ReadableStream
    │   └── existence     → await Bun.file(path).exists()               (BUN-RT-03)
    │       ⚠ .size === 0 is also the size of a nonexistent file
    │
    └── WRITE
        ├── ready payload (string, Blob, TypedArray, Response, BunFile)
        │   → await Bun.write(dest, data)
        ├── incremental / in a loop → Bun.file(p).writer() → FileSink
        │   └── .write() buffers · .flush() writes · .end() closes      (BUN-RT-04)
        └── append → node:fs (Bun.write overwrites)
```

`Bun.file().text()` and `Bun.write()` are asynchronous and do not block the event loop. Inside a `Bun.serve` handler that matters (`BUN-RT-08`); in a short-lived CLI, synchronous `node:fs` is acceptable.

### I came from Node and my code does not run. What to check?

Walk through in order. The first three cover most cases.

```
1. ReferenceError: Bun is not defined
   → the process is `node`, not `bun`                                  (BUN-CORE-01)
     ├── a CLI with shebang #!/usr/bin/env node? → bun run --bun <cli> or bunx --bun <cli>
     └── your code? → run it with `bun`, or swap the Bun global for node:*

2. Cannot find name 'Bun' (a TYPE error, not a runtime one)
   → @types/bun is missing: bun add -d @types/bun
     └── TypeScript 6.0+ also needs "types": ["bun"] in compilerOptions

3. Error inside a require()
   └── does the module have top-level await? → use import or import()  (BUN-CORE-04)

4. A node:* module behaves differently
   → read the compatibility page BEFORE suspecting your code — § 26    (BUN-CORE-05, BUN-SYS-07)

5. A package did not work after installing
   ├── does it depend on postinstall? → Bun does not run dependency lifecycle scripts by default
   │   → bun pm untrusted, then trustedDependencies / bun pm trust — § 15
   └── does it import something it did not declare (phantom dependency)?
       → the isolated linker exposes this; hoisted hid it — § 16

6. It runs but the type is wrong in production
   → Bun does not type check on run: bun check (or tsc --noEmit) in CI  (BUN-CORE-02)
```

### I need to run a process or a command. Which API?

```
Is it a shell command with pipe, redirect, glob or variable?
├── YES
│   ├── cross-platform (Windows included)
│   │   → Bun.$ — builtins for ls/cd/rm, interpolation escaped by default — § 24
│   └── POSIX-only and trivial
│       → Bun.spawn(["sh", "-c", …]) works, but escaping is yours      (BUN-SYS-02)
│
└── NO — it is running a binary with arguments
    ├── inside an HTTP server or code with a live event loop
    │   → Bun.spawn(cmd, { … })   ← not spawnSync here                 (BUN-RT-08)
    │      ├── deadline     → { timeout, killSignal }                  (BUN-RT-09)
    │      ├── cancellation → { signal }
    │      ├── write stdin  → { stdin: "pipe" } → proc.stdin.write()
    │      └── read stdout  → await proc.stdout.text()
    ├── in a short-lived CLI, small output
    │   → Bun.spawnSync(cmd) → { success, stdout: Buffer, stderr: Buffer }
    │      └── unbounded output → { maxBuffer }
    └── an API identical to Node's (shared lib)
        → node:child_process
```

### Which `bun` command for this task?

```
What do you want to run?
├── a project file                 → bun <file>          (bun run <file>)
├── a package.json script          → bun run <script>
│   └── ⚠ a built-in bun command with the same name wins:
│         use `bun run <script>` in automation                           (BUN-CORE-06)
├── a binary of an installed dependency
│   ├── with the runtime the shebang asks for → bun run <bin>   (or bunx <bin>)
│   └── forcing the Bun runtime              → bun run --bun <bin>
├── an npm package you do not want to install → bunx <pkg>   (= bun x)
│   ├── pinned version            → bunx <pkg>@<version>                 (BUN-PKG-11)
│   ├── binary named ≠ package    → bunx -p <pkg> <bin>
│   └── forcing Bun               → bunx --bun <pkg>
│       ⚠ --bun comes BEFORE the name; after the name it goes to the package
└── a system command              → bun run <cmd>  (last in the resolution order)

Resolution order of `bun run <x>`:
  1. package.json script → 2. source file → 3. dependency binary
  → 4. system command (only with an explicit `bun run`)

Bun flags come right after `bun`:                                        (BUN-CORE-07)
  bun --watch run dev   ✔     bun run dev --watch   ✘ (goes to the script)
```

Reference: https://bun.com/docs/runtime/file-io · https://bun.com/docs/runtime/child-process · https://bun.com/docs/runtime · https://bun.com/docs/pm/bunx

---

## 6. Running code

| I need | API |
| --- | --- |
| Run a TS/TSX/JSX file with no build | `bun <file>` (same as `bun run <file>`) |
| Run a `package.json` script from automation | `bun run <script>` (`BUN-CORE-06`) |
| Restart the process on change, with clean state | `bun --watch <file>` |
| Reload a dev server keeping `globalThis` | `bun --hot <file>` (`BUN-RT-11`) |
| Run a module before the entrypoint | `bun --preload ./setup.ts run ./index.ts` — `-r`, `--require` and `--import` are aliases |
| Force Bun on a CLI with a `node` shebang | `bun run --bun <bin>` |
| Type check, then run | `bun --check <file>` |
| Read the program from stdin | `echo "console.log(1)" \| bun run -` |

```bash
bun index.tsx                             # TS + JSX, no build
bun run dev                               # package.json script
bun --watch run dev                       # runtime flag before the subcommand (BUN-CORE-07)
bun --preload ./setup.ts run ./index.ts   # preload runs first
bun run --bun vite                        # Vite's CLI on the Bun runtime
bun --check src/index.ts                  # exits 1 and runs nothing on a type error
```

### Flag placement

- A **runtime** flag (`--watch`, `--hot`, `--bun`, `--preload`/`-r`, `--no-env-file`) goes right after `bun`.
- A **subcommand** flag (`--filter`, `--frozen-lockfile`, `--production`, `--coverage`) goes after the subcommand.
- A flag after the script or package name is passed through to the target: `bun run dev --watch` hands `--watch` to the script (`BUN-CORE-07`).

### `--watch` × `--hot`

| | `--watch` | `--hot` |
| --- | --- | --- |
| What it does | **hard restart**: kills and restarts the process | **soft reload**: re-evaluates modules in the live process |
| `globalThis` | reset on every reload | **preserved** |
| Connections, timers, server | lost | kept |
| Arguments and env | the same as the initial run | — |
| Before restarting | runs the kill signal handlers (`SIGTERM` by default, `--watch-kill-signal` changes it) | — |
| If the process crashes | tries to restart | — |
| Reach | imported files; works with `bun test` and `bun build` | imported files **outside `node_modules`** |
| Good for | tests, CLI, anything that needs clean state | HTTP server in development |

```ts
// server.ts — run with: bun --hot server.ts
declare global { var reloads: number }
globalThis.reloads ??= 0;
globalThis.reloads++;

Bun.serve({
  port: 3000,
  routes: {
    // `routes` and not a bare `fetch` — BUN-HTTP-01
    "/reloads": () => new Response(`reloads: ${globalThis.reloads}`),
  },
});
```

- Preserved state hides an initialization error: a cache populated on the first load stays populated after the populating code breaks. For tests and jobs, `--watch` (`BUN-RT-11`).
- `bun --hot` is not browser HMR; browser HMR is § 20.
- `--no-clear-screen` keeps the terminal output between reloads.

### `--preload`

- Use it to register a plugin, inject a global or install instrumentation without an `import` that exists only for its side effect.
- `bunfig.toml` `preload = [...]` is the persistent form; `[test] preload` is the same field scoped to `bun test` (§ 13).
- In `bun test`, the preload is the place that runs before the test file's imports — see [Bun Test](bun-test.md).

Reference: https://bun.com/docs/runtime · https://bun.com/docs/runtime/watch-mode · https://bun.com/docs/runtime/check

---

## 7. Modules, TypeScript and JSX

| I need | API |
| --- | --- |
| Type check the project | `bun check` (replaces `tsc --noEmit`; keep `tsc` for `.d.ts`) |
| Type check before tests or a build | `bun test --check` · `bun build --check ./app.ts` |
| A path alias that works everywhere | `compilerOptions.paths` in `tsconfig.json`, or `"imports"` with `#` in `package.json` |
| JSX without importing React | `"jsx": "react-jsx"` in `tsconfig.json` |
| `__dirname` / `__filename` in ESM | `import.meta.dir` / `import.meta.path` |
| No network install at runtime | `node_modules` present, or `bun --no-install` (`BUN-RT-12`) |
| A resource closed at scope exit | `using` / `await using` |

```jsonc
// tsconfig.json — the compilerOptions Bun's docs recommend (excerpt)
{
  "compilerOptions": {
    "lib": ["ESNext"],
    "jsx": "react-jsx",
    "types": ["bun"],          // required from TypeScript 6.0 on
    "moduleResolution": "bundler",
    "noEmit": true,
    "paths": { "@/*": ["./src/*"] }
  }
}
```

```json
{ "scripts": { "typecheck": "bun check" } }
```

### Resolution

- An extensionless local ESM import (`./hello`) tries `.tsx`, `.jsx`, `.mts`, `.ts`, `.mjs`, `.js`, `.cts`, `.cjs`, `.json`, then the same for `hello/index.*`. `require()` tries CommonJS extensions first; imports inside `node_modules` try JavaScript before TypeScript.
- `from "./x.js"` also resolves `./x.ts` (TypeScript's file extension substitution). Outside `node_modules`, `.mjs` also matches `.mts`. `.cjs` is not rewritten to `.cts`.
- `resolve.alias` from `vite.config.ts` is not read by Bun. An alias declared only there breaks in `bun test` and in any run outside Vite; declare it in `compilerOptions.paths`.

### JSX

| Value of `jsx` | What `<Box width={5}>Olá</Box>` becomes |
| --- | --- |
| `"react"` | `React.createElement(Box, { width: 5 }, "Olá")` — `React` in scope |
| `"react-jsx"` | `import { jsx } from "react/jsx-runtime"` — no `React` import |
| `"react-jsxdev"` | `import { jsxDEV } from "react/jsx-dev-runtime"`, with debug arguments |
| `"preserve"` | ignored: Bun still compiles JSX; `bun build --jsx-runtime=preserve` keeps it in the output |

- `jsxFactory` and `jsxFragmentFactory` apply with `jsx: "react"`; `jsxImportSource` applies with `react-jsx`/`react-jsxdev` (Bun appends `/jsx-runtime` or `/jsx-dev-runtime`).
- `"jsx": "react-jsx"`, the value the Vite + React templates ship, is the value Bun's recommended `tsconfig.json` uses: JSX that works in Vite works under Bun with no change.
- Per-file pragmas: `// @jsx h`, `// @jsxFrag MyFragment`, `// @jsxImportSource preact`.

### ESM and CJS

```ts
import { criarPedido } from "./pedidos.ts";
const { formatarMoeda } = require("./formatacao.cjs"); // same file, no ceremony
```

- `require()` of ESM returns the module namespace; `require()` of CJS returns `module.exports`.
- `require()` of a module with top-level `await` fails; use `import` or `import()` (`BUN-CORE-04`).

### `import.meta`

```ts
import.meta.dir;       // "/app/src"              — like __dirname
import.meta.path;      // "/app/src/pedidos.ts"   — like __filename
import.meta.file;      // "pedidos.ts"
import.meta.url;       // "file:///app/src/pedidos.ts"
import.meta.main;      // true if this file is the entrypoint of `bun run`
import.meta.env;       // alias of process.env
import.meta.resolve("zod"); // URL of the resolved module
```

`import.meta.dirname` and `import.meta.filename` are aliases, for Node compatibility.

### Auto-install

- With no `node_modules` in the importing file's directory or above, Bun switches to its own resolution and installs each imported package into the global cache.
- The version comes from `bun.lock` at the project root, else from the root `package.json`, else `latest`.
- In a production image without `node_modules` this is a network install at execution time. Copy `node_modules` or run with `--no-install` (`BUN-RT-12`).
- Bun's Docker images turn off the runtime transpiler cache (`BUN_RUNTIME_TRANSPILER_CACHE_PATH`).

### `using`

```ts
{
  using arquivo = Bun.file("pedidos.ndjson").writer();
  arquivo.write(linha);
} // the writer's [Symbol.dispose] runs here, even if the line above throws
```

| Point | State |
| --- | --- |
| Standard | TC39 *Explicit Resource Management* |
| How it works | the object defines `[Symbol.dispose]`, or `[Symbol.asyncDispose]` for `await using` |
| TypeScript | TS ≥ 5.2; `lib` includes `"esnext"` or `"esnext.disposable"` (`["ESNext"]` above covers it) |
| Failure mode | without the `lib`, the code runs and the type check fails on a missing `Symbol.dispose` |

Reference: https://bun.com/docs/runtime/check · https://bun.com/docs/typescript · https://bun.com/docs/typescript-6 · https://bun.com/docs/runtime/module-resolution · https://bun.com/docs/runtime/jsx · https://bun.com/docs/runtime/auto-install · https://bun.com/docs/runtime/environment-variables · https://bun.com/docs/runtime/child-process · https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-2.html

---

## 8. Reading and writing files

| I need | API |
| --- | --- |
| Read a whole file | `await Bun.file(p).text()` / `.json()` / `.bytes()` |
| Read a large file in chunks | `Bun.file(p).stream()` → `ReadableStream` |
| Check that a file exists | `await Bun.file(p).exists()` (`BUN-RT-03`) |
| Write a ready payload | `await Bun.write(dest, data)` |
| Copy a file / save an HTTP response | `Bun.write(Bun.file(dst), Bun.file(src))` / `Bun.write(p, await fetch(url))` |
| Write in a loop | `Bun.file(p).writer()` → `FileSink` (`BUN-RT-04`) |
| Append | `node:fs` (`Bun.write` overwrites) |
| `mkdir`, `readdir`, `rm`, `stat`, `chmod`, `watch` | `node:fs` / `node:fs/promises` (`BUN-RT-01`) |

```ts
import { mkdir, readdir } from "node:fs/promises";

const contrato = Bun.file("contratos/2026-08.json"); // lazy: nothing read yet (BUN-RT-02)

if (!(await contrato.exists())) {                       // not .size === 0 (BUN-RT-03)
  throw new Error("contrato ausente");
}
const dados = await contrato.json();

await mkdir("saida", { recursive: true });              // directories: node:fs (BUN-RT-01)
await Bun.write("saida/resumo.txt", JSON.stringify(dados));
await Bun.write(Bun.file("saida/copia.json"), contrato); // file copy
console.log(await readdir("saida"));

const relatorio = Bun.file("saida/relatorio.ndjson").writer({ highWaterMark: 1024 * 1024 });
for (const pedido of dados.pedidos) {
  relatorio.write(JSON.stringify(pedido) + "\n");       // buffers
}
await relatorio.end();                                   // flushes and closes (BUN-RT-04)
```

- `Bun.file(p)` returns a lazy `BunFile` with the `Blob` interface; `.size` and `.type` of a missing file are `0` and `"text/plain;charset=utf-8"`, the same as an empty file.
- `Bun.write(dest, data)` accepts a destination of `string | URL | BunFile | number` and data of `string | Blob | BunFile | ArrayBuffer | TypedArray | Response`.
- `Bun.stdin`, `Bun.stdout` and `Bun.stderr` are `BunFile`s: `await Bun.write(Bun.stdout, Bun.file(p))` is a `cat`.
- The `bun` process stays alive while a `FileSink` is open; `.unref()` removes that tie, `.ref()` restores it.
- `.flush()` writes the buffer and returns the number of bytes; the buffer also flushes when it reaches `highWaterMark`.
- Synchronous `node:fs` (`readFileSync`) blocks the whole event loop inside `Bun.serve` (`BUN-RT-08`).

Reference: https://bun.com/docs/runtime/file-io · https://bun.com/docs/runtime/streams

---

## 9. Environment variables

| I need | API |
| --- | --- |
| Load `.env` files | nothing: Bun loads them; `dotenv` is unnecessary |
| Read a variable | `process.env.X` (= `Bun.env.X` = `import.meta.env.X`) |
| Pick which files are read | `bun --env-file=.env.ci src/index.ts` (repeatable) |
| Turn off automatic loading | `bun run --no-env-file index.ts`, or `env = false` in `bunfig.toml` |
| A literal `$` in a value | escape it: `\$` (`BUN-RT-07`) |
| A required variable | validate at startup (`BUN-RT-06`) |
| A production secret | the orchestrator or a secret manager, not `.env` (`BUN-RT-05`) |

Files read automatically, in **increasing** precedence:

1. `.env`
2. `.env.production` · `.env.development` · `.env.test` — by `NODE_ENV`
3. `.env.local` — **not loaded when `NODE_ENV=test`**
4. `.env.production.local` · `.env.development.local` · `.env.test.local` — by `NODE_ENV`

```ini
# .env — expansion is on by default
DB_PASSWORD=s3nh4\$com\$cifrao
DB_URL=postgres://$DB_USER:$DB_PASSWORD@$DB_HOST:$DB_PORT/$DB_NAME
```

```ts
// src/config.ts — the type says "present", the check makes it true (BUN-RT-06)
declare module "bun" {
  interface Env {
    DATABASE_URL: string;
  }
}

const databaseUrl = Bun.env.DATABASE_URL;
if (!databaseUrl) throw new Error("DATABASE_URL is not set");
export const config = { databaseUrl };
```

- `--env-file` files are read even with automatic loading off.
- When Bun is invoked as `node` (`bun --bun`, `bunx --bun`, a `node` symlink), automatic `.env` loading is off, so Vite's `loadEnv` picks the right `.env.{mode}`. An explicit `--env-file` still applies.
- `.env.local` beats `.env.production`: "my production value did not apply" usually means a `.env.local` on the machine.

### `import.meta.env` under Bun and under Vite

| | Bun (`bun run`) | `bun test` | Vite |
| --- | --- | --- | --- |
| What it is | alias of `process.env`, read at runtime | alias of `process.env`, plus five Vite keys | constants replaced at build |
| Name filter | none | none | `VITE_` prefix reaches client code |
| Which `.env` is read | list above, by `NODE_ENV` | list above, with `NODE_ENV=test` | by **mode**: `.env` < `.env.local` < `.env.[mode]` < `.env.[mode].local` |
| `MODE`, `DEV`, `PROD`, `SSR`, `BASE_URL` | not provided (Inference: `undefined`, because the docs list them for `bun test` only) | `"test"`, `true`, `false`, `true` (or `false` with a `document`), `"/"` | injected by Vite |

- `import.meta.env.VITE_API_URL` works under Bun when the variable is in the environment or in a loaded `.env`: Bun does not filter by prefix.
- A variable without `VITE_` is invisible in the browser and visible under Bun: a test can pass on a value the app never sees.
- A component that receives configuration by prop or through an injectable config module avoids the divergence.

Reference: https://bun.com/docs/runtime/environment-variables · https://bun.com/docs/test/runtime-behavior · https://vite.dev/guide/env-and-mode

---

## 10. Processes

| I need | API |
| --- | --- |
| Run a binary inside a server or a live event loop | `Bun.spawn(cmd, opts)` (`BUN-RT-08`) |
| Run a binary in a short CLI | `Bun.spawnSync(cmd)` → `{ success, stdout, stderr }` |
| A deadline | `{ timeout, killSignal }` (`BUN-RT-09`) |
| Cancellation | `{ signal: controller.signal }` (`BUN-RT-09`) |
| Capture `stderr` | `{ stderr: "pipe" }` |
| Write to the child's stdin | `{ stdin: "pipe" }` → `proc.stdin.write()` / `.end()` |
| Cap the output of a sync child | `Bun.spawnSync({ cmd, maxBuffer })` |
| Pipes, redirects, globs, cross-platform | `Bun.$` — § 24 |
| An API identical to Node's | `node:child_process` |

```ts
const proc = Bun.spawn(["git", "log", "--oneline", "-n", "20"], {
  cwd: "/srv/repo",
  env: { ...process.env, GIT_PAGER: "cat" },
  timeout: 10_000,          // ms; kills the process when it runs out (BUN-RT-09)
  killSignal: "SIGKILL",    // default SIGTERM; also used when the AbortSignal fires
  stderr: "pipe",           // default "inherit"
});

const saida = await proc.stdout.text();   // stdout is a ReadableStream by default
await proc.exited;                         // resolves with the exit code
console.log(proc.exitCode, saida);

const controller = new AbortController();
Bun.spawn({ cmd: ["ffmpeg", "-i", "in.mp4", "out.webm"], signal: controller.signal });
controller.abort();                        // sends killSignal

const wc = Bun.spawn(["wc", "-l"], { stdin: "pipe" });
wc.stdin.write("a\nb\n");
wc.stdin.end();

const r = Bun.spawnSync({ cmd: ["yes"], maxBuffer: 100 }); // killed past 100 bytes
console.log(r.success);
```

- Defaults: `stdin` undefined (no input), `stdout: "pipe"`, `stderr: "inherit"` (so `proc.stderr` is `undefined`).
- `Bun.spawnSync` returns `success`, `stdout`/`stderr` as `Buffer`, and has no `stdin` stream.
- The docs' rule of thumb: `Bun.spawn` for HTTP servers and apps, `Bun.spawnSync` for command-line tools.
- The parent process stays alive while a child runs; `proc.unref()` detaches it.

Reference: https://bun.com/docs/runtime/child-process

---

## 11. Hashing and passwords

| I need | API |
| --- | --- |
| Store or check a user password | `Bun.password.hash` / `.verify` (`BUN-RT-10`) |
| Integrity, signature, strong checksum | `new Bun.CryptoHasher("sha256")` |
| Hash table key, dedupe, partitioning | `Bun.hash(…)` — non-cryptographic |

```ts
// Sign-up — argon2id by default, salt embedded in the result
const hash = await Bun.password.hash(senhaEmClaro);
// => "$argon2id$v=19$m=65536,t=2,p=1$…"

// Login — the algorithm is read from the hash itself
const ok = await Bun.password.verify(senhaEmClaro, usuario.senhaHash);

// Explicit parameters (the docs' example values are low on purpose: calibrate)
await Bun.password.hash(senhaEmClaro, { algorithm: "argon2id", memoryCost: 65536, timeCost: 2 });
await Bun.password.hash(senhaEmClaro, { algorithm: "bcrypt", cost: 12 });

// Integrity, not passwords
const digest = new Bun.CryptoHasher("sha256").update(conteudo).digest("hex");
```

- `Bun.hash` is described by the docs as non-cryptographic; for a password, token or secret it is a vulnerability (`BUN-RT-10`).
- No salt parameter: the salt is generated and stored inside the hash (PHC format for argon2, MCF for bcrypt).
- `verify` detects the algorithm, so changing `hash` settings keeps old hashes valid.
- `hashSync`/`verifySync` exist and block; on a server use the async versions.
- `algorithm: "argon2id" | "argon2i" | "argon2d"` with `memoryCost` (KiB, minimum 8) and `timeCost`; `algorithm: "bcrypt"` with `cost` 4–31.
- With bcrypt, a password above 72 bytes goes through SHA-512 first instead of being truncated.

Reference: https://bun.com/docs/runtime/hashing

---

## 12. Utilities

| I need | API |
| --- | --- |
| Path of an executable (replaces the `which` package) | `Bun.which("psql")` → path or `null` |
| Sortable primary key | `Bun.randomUUIDv7()` |
| Wait | `await Bun.sleep(ms)` · `Bun.sleepSync(ms)` in a CLI |
| Structural equality | `Bun.deepEquals(a, b)` |
| Escape HTML | `Bun.escapeHTML(s)` |
| Was this file run directly? | `import.meta.path === Bun.main` (or `import.meta.main`) |
| Compress | `Bun.gzipSync`, `Bun.deflateSync`, `Bun.zstdCompressSync`, and inverses |
| Collect a stream | `Bun.readableStreamToText` / `ToJSON` / `ToBytes` / `ToBlob` / `ToFormData` |

```ts
Bun.version;                     // version of the running CLI
Bun.which("psql");               // "/usr/bin/psql" or null
const id = Bun.randomUUIDv7();   // "hex" by default; "base64", "base64url" or "buffer"
await Bun.sleep(250);
Bun.fileURLToPath(import.meta.url);
Bun.pathToFileURL("/srv/app/index.ts");

const zipped = Bun.gzipSync(new TextEncoder().encode("olá"));
const texto = new TextDecoder().decode(Bun.gunzipSync(zipped));

const corpo = await Bun.readableStreamToJSON(new Response('{"ok":true}').body!);
```

- `Bun.randomUUIDv7()` values from one process always increase, also across Workers; the last 8 bytes are cryptographically random. Prefer it over `crypto.randomUUID()` (v4) for a sortable key.
- Web streams (`ReadableStream`, `WritableStream`, `TransformStream`) are globals, and `node:stream` exists too; `isReadable`/`isWritable` from `node:stream` only understand Node streams (§ 26).

Reference: https://bun.com/docs/runtime/utils · https://bun.com/docs/runtime/streams

---

## 13. bunfig.toml

| I need | Where |
| --- | --- |
| Project configuration | `bunfig.toml` at the project root, next to `package.json` |
| Package-manager defaults for the machine | `$HOME/.bunfig.toml` or `$XDG_CONFIG_HOME/.bunfig.toml` — **with a dot** |
| Run code before every entrypoint | top-level `preload` |
| Turn off `.env` loading | top-level `env = false` |
| Declare the linker | `[install] linker` (`BUN-PKG-10`) |
| Test-runner settings | `[test]` — see [Bun Test](bun-test.md) |

```toml
# bunfig.toml — project root

# --- top level: runtime ---
preload = ["./instrumentacao.ts"]   # runs before any entrypoint
jsx = "react-jsx"                   # same keys as tsconfig (§ 7)
env = false                         # turns off automatic .env loading (§ 9)
logLevel = "warn"                   # "debug" | "warn" | "error"

[install]
linker = "isolated"                 # "hoisted" | "isolated" (§ 16)
ignoreScripts = true                # blocks all lifecycle scripts (§ 15)
minimumReleaseAge = 259200          # seconds (§ 15)
frozenLockfile = true               # equivalent to --frozen-lockfile (§ 14)
production = false                  # no devDependencies; freezes the lockfile

[run]
bun = true                          # aliases `node` to `bun` inside scripts
shell = "system"                    # "bun" | "system"
silent = false

[serve]
port = 3000                         # default port of Bun.serve()
```

- The global file is read only by package-manager commands (`bun install`, `bun add`, `bun remove`, `bun update`, `bun pm`, `bunx`). When both exist, keys in the local file override the same keys in the global one.
- `bun run` loads only the project's local `bunfig.toml`.
- A CLI flag overrides `bunfig.toml` where the equivalent exists.
- A project file copied to `$HOME/bunfig.toml` (no dot) is never read, and nothing warns.
- Monorepo: whether a member package inherits the root `bunfig.toml` is not documented. Treat it as resolved from the directory where the command runs.
- Other sections exist (`[lint]`, `[fmt]`, `[test]`, more `[install]` keys); this doc covers the ones above.

Reference: https://bun.com/docs/runtime/bunfig

---

## 14. Install and CI

| I need | Command |
| --- | --- |
| Install everything | `bun install` |
| Add a dependency / devDependency / peer | `bun add zod` · `bun add -d @types/bun` · `bun add --peer react` |
| Exact version (no `^`) | `bun add --exact zod` |
| Update within ranges / across majors | `bun update` · `bun update --latest` |
| Reproducible install in CI | `bun ci` = `bun install --frozen-lockfile` (`BUN-PKG-02`) |
| Check the lockfile without installing | `bun install --frozen-lockfile --dry-run` |
| Install without devDependencies | `bun install --production` (implies `--frozen-lockfile`) |
| Remove devDependencies already installed | `bun prune --production` (`BUN-PKG-05`) |
| Migrate `bun.lockb` to text | `bun install --save-text-lockfile --frozen-lockfile --lockfile-only`, then delete `bun.lockb` |

```yaml
# .github/workflows/ci.yml
steps:
  - uses: actions/checkout@v4

  # Pin Bun: the action otherwise reads packageManager / engines.bun and falls back to latest.
  - uses: oven-sh/setup-bun@v2
    with:
      bun-version: 1.5.0        # or: bun-version-file: .bun-version

  # --frozen-lockfile does not fail when bun.lock is missing (BUN-PKG-01)
  - name: lockfile present
    run: test -f bun.lock || (echo "bun.lock missing — build is not reproducible" && exit 1)

  - run: bun ci                 # BUN-PKG-02
  - run: bun check              # BUN-CORE-02
  - run: bun run build
```

### What `bun install` does

- Installs `dependencies`, `devDependencies`, `optionalDependencies`, and `peerDependencies` by default.
- Runs your project's own `{pre|post}install` and `{pre|post}prepare` scripts; dependency lifecycle scripts are blocked (§ 15).
- Writes `bun.lock`, a text lockfile, default since Bun 1.2. Commit it (`BUN-PKG-01`).
- `--cpu`/`--os` force the target platform; the lockfile stays the same across platforms.
- `--omit dev|peer|optional` excludes a type, including in transitive dependencies; unlike `--production`, it does not freeze the lockfile.

### What `--frozen-lockfile` checks

| Situation | What `--frozen-lockfile` does |
| --- | --- |
| `bun.lock` present and agreeing with `package.json` | installs the exact locked versions |
| `bun.lock` present and diverging | **fails** |
| No lockfile | installs from `package.json`, **without failing and without writing a lockfile** |
| A `package-lock.json`, `yarn.lock` or `pnpm-lock.yaml`, no `bun.lock` | migrates in memory, fails on mismatch, writes nothing |
| A workspace in `bun.lock` without `package.json` (after `turbo prune`) | skips it with a `note:`; fails if another workspace depends on it |

- The flag protects against divergence, not absence: that is why `BUN-PKG-01` and `BUN-PKG-02` are separate rules, and the CI above has a guard.
- Bun does not turn on `--frozen-lockfile` in CI by itself.
- In a full monorepo, `bun ci` at the root installs all workspaces; `--filter` restricts.
- `bun install --production --frozen-lockfile` is redundant, not contradictory.

### Lockfile migration

- `bun install` without `bun.lock` migrates `package-lock.json`/`npm-shrinkwrap.json` (`lockfileVersion` 2–4), `yarn.lock` and `pnpm-lock.yaml`, keeping the original.
- npm's `lockfileVersion` 1 (npm 6 or older) is not migrated: Bun warns and resolves from `package.json`.
- `bun pm migrate` converts without installing.

Reference: https://bun.com/docs/pm/cli/install · https://bun.com/docs/pm/lockfile · https://bun.com/docs/pm/cli/prune · https://bun.com/docs/guides/runtime/cicd · https://bun.com/docs/runtime/check · https://github.com/oven-sh/setup-bun

---

## 15. Lifecycle scripts and trustedDependencies

| I need | Action |
| --- | --- |
| See what was blocked, with the exact command | `bun pm untrusted` |
| Trust one package after reading its script | `bun pm trust <pkg>` (`BUN-PKG-03`) |
| See the built-in allow-list | `bun pm default-trusted` |
| Keep `sharp`/`esbuild` working after declaring a list | re-include them in `trustedDependencies` (`BUN-PKG-04`) |
| No lifecycle scripts at all | `trustedDependencies: []`, or `bun install --ignore-scripts`, or `[install] ignoreScripts = true` |
| Skip versions published in the last N | `[install] minimumReleaseAge` |

| `package.json` | Who may run a lifecycle script |
| --- | --- |
| `trustedDependencies` absent | packages on Bun's built-in list — **npm-sourced only** |
| `trustedDependencies: ["pkg-a"]` | **only** `pkg-a`; the built-in list is ignored |
| `trustedDependencies: []` | no package |

```bash
bun pm untrusted
# ./node_modules/@biomejs/biome @1.8.3
#  » [postinstall]: node scripts/postinstall.js
# These dependencies had their lifecycle scripts blocked during install.

bun pm trust @biomejs/biome   # runs it now and adds it to trustedDependencies
```

```json
{
  "trustedDependencies": ["@biomejs/biome", "sharp", "esbuild"]
}
```

```toml
# bunfig.toml — supply-chain delay
[install]
minimumReleaseAge = 259200                        # 3 days; also accepts "3d", "12 hours"
minimumReleaseAgeExcludes = ["@types/node", "typescript"]
```

- Declaring `trustedDependencies` **replaces** the built-in list: one entry turns off `sharp`, `esbuild` and the rest, with the symptom far from the cause (`BUN-PKG-04`).
- `file:`, `link:`, `git:` and `github:` dependencies need an explicit entry even if the name matches the built-in list.
- `bun pm untrusted` is the surface that shows the command being authorized; pasting its output in the PR turns review into an artifact (`BUN-PKG-03`). `bun pm trust --all` approves without reading.
- `bun ci` runs trusted scripts only for packages it installs, not for one already in `node_modules`.
- The exit code of `bun pm untrusted` is not documented. A CI gate compares its output with a committed baseline:

```bash
bun pm untrusted > untrusted.atual.txt
diff -u untrusted.esperado.txt untrusted.atual.txt   # the diff gives the exit code
```

- `minimumReleaseAge` affects new resolution only (locked versions stay), applies to transitive dependencies, and skips clusters of quick releases, looking at most 7 days further back. An exact version request skips that stability check.
- For a scanning service, see the Security Scanner API.

Reference: https://bun.com/docs/pm/lifecycle · https://bun.com/docs/pm/cli/pm · https://bun.com/docs/pm/cli/install · https://bun.com/docs/pm/security-scanner-api

---

## 16. node_modules layout

| I need | Setting |
| --- | --- |
| pnpm-style isolation (no phantom dependencies) | `[install] linker = "isolated"` |
| npm/Yarn flat layout | `[install] linker = "hoisted"` |
| Strict isolation inside the store | `hoist = false` with `isolated` |
| Faster warm installs across projects | `[install] globalStore = true` (off by default) |
| A one-off re-layout | `bun install --linker isolated` after `rm -rf node_modules` |

Default linker when none is declared — `configVersion` is a field Bun writes in `bun.lock`:

| `configVersion` | Workspaces? | Default linker |
| --- | --- | --- |
| `1` (new project) | yes | **`isolated`** |
| `1` | no | `hoisted` |
| `0` (pre-v1.3.2 project, or migrated from npm/yarn) | any | `hoisted` |

```bash
grep configVersion bun.lock     # absent ⇒ treat as 0
```

```toml
# bunfig.toml — declare the linker; do not inherit the default (BUN-PKG-10)
[install]
linker = "isolated"
hoist = false
```

- A migration from pnpm writes `configVersion = 1`; without workspaces that is `hoisted`. A single-package app migrated from pnpm loses isolation silently, and phantom dependencies come back.
- After changing the linker, `rm -rf node_modules && bun install`: an install over the old tree does not reorganize it.
- `isolated` keeps a store in `node_modules/.bun/<pkg>@<version>/` with symlinks. By default `node_modules/.bun/node_modules` still exposes every package to the store; `hoist = false` removes it. The root `node_modules` stays visible either way (direct dependencies, workspace packages, `publicHoistPattern`).

| | Hoisted (npm/Yarn) | Isolated (pnpm model) |
| --- | --- | --- |
| Access to dependencies | anything hoisted | only the declared ones |
| Phantom dependencies | possible | prevented |
| Tools that scan `node_modules` | standard | may break |
| Best for | single project, legacy code | monorepo, library |

Reference: https://bun.com/docs/pm/isolated-installs · https://bun.com/docs/pm/global-store · https://bun.com/docs/runtime/bunfig

---

## 17. Workspaces and catalogs

| I need | API |
| --- | --- |
| Declare the packages | `"workspaces": ["packages/**", "!packages/**/template/**"]` at the root |
| Depend on a sibling package | `"@loja/dominio": "workspace:*"` |
| One version for many packages | `catalog` / `catalogs` at the root + `"catalog:"` in members (`BUN-PKG-06`) |
| Add a dependency to one package | `cd packages/api && bun add zod` |
| Add to the catalog | `bun add react --catalog` |
| Install one workspace | `bun install --filter './packages/api'` |
| Run a script in several packages | `bun run --filter 'ba*' build` · `bun run --workspaces test` |
| Publish a member | `bun publish` / `bun pm pack` (`BUN-PKG-07`) |

```json
{
  "name": "loja",
  "private": true,
  "workspaces": {
    "packages": ["packages/*"],
    "catalog":  { "react": "^19.0.0", "react-dom": "^19.0.0" },
    "catalogs": { "testing": { "@testing-library/react": "16.3.0" } }
  }
}
```

```json
{
  "name": "@loja/web",
  "dependencies":    { "react": "catalog:", "react-dom": "catalog:", "@loja/dominio": "workspace:*" },
  "devDependencies": { "@testing-library/react": "catalog:testing" }
}
```

### The root `package.json`

- The workspaces guide says the root has no `dependencies`/`devDependencies` and declares `"private": true` (`BUN-PKG-12`).
- A dependency that lives only at the root works through hoisting and breaks when the package is extracted or published.
- Criterion that reconciles the guide with common practice: a dependency some package **imports** goes in that package; a tool the repository **runs** (`typescript`, `@types/bun`, linter) may stay at the root.

### Workspaces and catalogs, details

- `bun add` inside a member writes to that member's `package.json` and to the single root `bun.lock`.
- On publish: `workspace:*` → `1.0.1`, `workspace:^` → `^1.0.1`, `workspace:~` → `~1.0.1`; an explicit `workspace:1.0.2` wins.
- `catalog:` works in `dependencies`, `devDependencies`, `optionalDependencies`, `peerDependencies` and as the value of a root `overrides` rule.
- `catalog` and `catalogs` also work at the top level of the root `package.json`. Declaring them at the top level of a **member** is not documented.
- `catalog:default` = `catalog:`; the same package in `catalog` and `catalogs.default` is an error.
- `catalog:` does not resolve inside a published package; `bun publish` and `bun pm pack` replace it with the real range.
- `--filter` accepts a name glob, a `./path`, and `!` negation.

### Where a field lives

| Field / command | Scope | Status |
| --- | --- | --- |
| `overrides` / `resolutions` | root only; ignored in a workspace | verified (`BUN-PKG-08`) |
| `patchedDependencies` | root only; `bun install` warns in a workspace | verified |
| `catalog` / `catalogs` declaration | root (inside `workspaces` or top level) | verified for the root |
| `catalog:` reference | root and workspace `package.json` | verified |
| `bun.lock` | one, at the root | verified |
| `trustedDependencies` | — | **not documented**: declare at the root and check that `bun pm untrusted` is empty |
| `bunfig.toml` | — | **not documented** (§ 13) |

### Type checking a monorepo

- `bun check` checks the project of the nearest `tsconfig.json`; `bun check -b` follows `references` like `tsc -b`; `bun check -p packages/server` targets one project.

Reference: https://bun.com/docs/pm/workspaces · https://bun.com/docs/guides/install/workspaces · https://bun.com/docs/pm/catalogs · https://bun.com/docs/pm/filter · https://bun.com/docs/pm/cli/patch · https://bun.com/docs/runtime/check

---

## 18. Overrides, patches and inspection

| I need | Command / field |
| --- | --- |
| Pin a transitive dependency | `overrides` (or Yarn's `resolutions`) in the root `package.json` (`BUN-PKG-08`) |
| Edit a package in `node_modules` | `bun patch <pkg>` → edit → `bun patch --commit <pkg>` (`BUN-PKG-09`) |
| Which updates exist | `bun outdated` |
| Why a package is installed | `bun why <pkg>` |
| Known vulnerabilities | `bun audit` (reads `bun.lock`; no `node_modules` needed) |
| List resolved dependencies | `bun pm ls` |
| Run a package binary without installing | `bunx <pkg>@<version>` (`BUN-PKG-11`) |

```json
{
  "overrides": {
    "semver@<7.5.2": "7.5.2",
    "micromatch>picomatch": "^2.3.2",
    "quux": "npm:@meuorg/quux@^1.0.0",
    "foo": "catalog:"
  }
}
```

```bash
bun patch react                 # 1. unlinked clone in node_modules (no cache symlink)
# edit node_modules/react/…     # 2. test locally
bun patch --commit react        # 3. writes patches/react@<v>.patch + patchedDependencies

bun outdated 'eslint*'          # Current | Update | Latest
bun why react                   # the chain that brought it in
bun audit --audit-level=high --prod
bunx uglify-js@3.14.0 app.js    # pinned
bunx -p @angular/cli ng new app # binary name ≠ package name
bunx --bun vite                 # --bun before the name
```

- `overrides` apply to `peerDependencies`; a value can be `npm:` (a fork), `catalog:`, or `"$name"` (reuse your declared range).
- Parent-scoped forms go one level only (`parent>child`); `a>b>c` is ignored with a warning.
- A version selector (`"semver@<7.5.2"`) compares with the range the dependent **declares**; dist-tag, `workspace:`, git and URL dependents never match.
- Skipping step 1 of `bun patch` can edit the package in the global cache, leaking to every project on the machine. Commit `patches/`.
- `bun outdated`: `Update` is the highest version within your range, `Latest` the registry's `latest` tag; a row where they differ needs a range change.
- `bun audit` never modifies files; `bun audit fix` upgrades within ranges, `--latest` crosses majors. `--ignore` takes GHSA or numeric IDs.
- `bunx` uses a local install first, then the global cache. With a version (`bunx my-cli@2`) it skips the local package.

Reference: https://bun.com/docs/pm/overrides · https://bun.com/docs/pm/cli/patch · https://bun.com/docs/pm/cli/outdated · https://bun.com/docs/pm/cli/why · https://bun.com/docs/pm/cli/audit · https://bun.com/docs/pm/cli/pm · https://bun.com/docs/pm/bunx

---

## 19. Bundling

A bundle is optional for server code: the runtime transpiles on import. Bundle when the code goes to the browser, to cut boot time, or to produce one artifact (§ 21).

| I need | API |
| --- | --- |
| Bundle from a script with logic | `await Bun.build({ … })` — rejects with `AggregateError` (`BUN-BUILD-01`) |
| Bundle from a `package.json` script | `bun build ./src/index.tsx --outdir ./dist` |
| Choose the runtime | `target: "browser" \| "bun" \| "node"` (`BUN-BUILD-03`, `BUN-BUILD-04`) |
| Replace a constant at build time | `define: { KEY: JSON.stringify(value) }` (`BUN-BUILD-02`) |
| Inline public env vars only | `env: "PUBLIC_*"` (prefix) |
| Keep dependencies out of a library bundle | `packages: "external"` (`BUN-BUILD-05`) |
| Keep one module out | `external: ["sharp"]` |
| Shared chunks | `splitting: true` (needs several entrypoints or dynamic `import()`) |
| Stack traces without shipping the map | `sourcemap: "external"` (`BUN-BUILD-06`) |
| Custom file type | a plugin with an anchored `filter` (`BUN-BUILD-07`), or `loader` |
| Type check before building | `bun build --check` |
| A single binary | `--compile` — § 21 |

```ts
// build.ts — equivalent to: bun build ./src/index.tsx --outdir ./dist --target browser --minify
const resultado = await Bun.build({
  entrypoints: ["./src/index.tsx"],
  outdir: "./dist",
  target: "browser",    // explicit (BUN-BUILD-03)
  format: "esm",        // default; "cjs" and "iife" are experimental
  splitting: true,      // default false
  minify: true,         // default false; or { whitespace, identifiers, syntax }
  sourcemap: "external",// default "none" (BUN-BUILD-06)
  define: {
    "process.env.NODE_ENV": JSON.stringify("production"),   // BUN-BUILD-02
    __VERSAO__: JSON.stringify(Bun.env.GIT_SHA ?? "dev"),
  },
  loader: { ".png": "dataurl", ".sql": "text" },
});
// no try/catch: an AggregateError fails the script (BUN-BUILD-01)

for (const artefato of resultado.outputs) {
  console.log(artefato.path, artefato.kind);
}
```

### `target` and `format`

| `target` | Export condition | What it assumes | Output mark |
| --- | --- | --- | --- |
| `"browser"` | `"browser"` | **default**; `node:*` imports, but calls like `fs.readFile` do not run | — |
| `"bun"` | Bun's | the Bun runtime; target of a fullstack app with HTML imports | `// @bun` (no re-transpile) |
| `"node"` | `"node"` | Node.js; **no polyfill of `Bun` nor `bun:*`** | — |

- A `#!/usr/bin/env bun` shebang in an entrypoint changes the default `target` to `"bun"`.
- `format: "cjs"` changes the default `target` to `"node"`.
- `target: "bun"` + `format: "cjs"` emits `// @bun @bun-cjs`, a wrapper not compatible with Node.js.

### What leaves the bundle

| Situation | Choice |
| --- | --- |
| Browser bundle of your app | everything internal (default `packages: "bundle"`) |
| Library published on npm | `packages: "external"` |
| Server that ships `node_modules` | `packages: "external"` |
| Server in a lean image without `node_modules` | default, or `--compile` |
| Native addon that cannot be bundled | `external` for it |

- A "package" is any import that does not start with `.`, `..` or `/`, unless `tsconfig` `paths` maps it to a file.

### Output options

| `sourcemap` | Produces |
| --- | --- |
| `"none"` | nothing (default) |
| `"linked"` | `.js.map` + `//# sourceMappingURL`; needs `outdir` or `outfile` |
| `"external"` | `.js.map` without the comment; a `//# debugId=` links bundle and map |
| `"inline"` | base64 map in the bundle: the whole source reaches every visitor |

- `define` keys are identifiers or property paths; values are JSON strings, bigints, identifiers or property paths, inlined as text.
- Built-in loaders: `js`, `jsx`, `ts`, `tsx`, `json`, `jsonc`, `toml`, `yaml`, `xml`, `text`, `binary`, `base64`, `dataurl`, `empty`, `copy`, `napi`, `sqlite`, `html`, `css`, `local-css`, `global-css`, `sh`, `file`.
- `bytecode` needs `target: "bun"` and a matching Bun version; in CommonJS it works without `compile` (writes `.jsc`), in ESM it needs `compile: true`; without `format` it assumes CommonJS. It does not obfuscate.
- The bundler type checks only with `--check`/`check: true` and does not generate `.d.ts`; keep `tsc` for declarations.

### Plugins

Same API for the runtime (`Bun.plugin`) and the bundler. Hooks: `onStart`, `onResolve`, `onLoad`, `onBeforeParse`, `onEnd`.

```ts
import type { BunPlugin } from "bun";

const sqlPlugin: BunPlugin = {
  name: "sql-loader",
  setup(build) {
    // anchored on the extension (BUN-BUILD-07)
    build.onLoad({ filter: /\.sql$/ }, async ({ path }) => ({
      loader: "js",
      contents: `export default ${JSON.stringify(await Bun.file(path).text())};`,
    }));
  },
};

await Bun.build({ entrypoints: ["./src/index.ts"], outdir: "./dist", target: "bun", plugins: [sqlPlugin] });
```

- `filter` is a `RegExp` on the path; `/.*/` runs the callback for every module, `node_modules` included.
- `namespace` defaults to `"file"`; `"bun"` and `"node"` cover built-ins.

Reference: https://bun.com/docs/bundler · https://bun.com/docs/bundler/loaders · https://bun.com/docs/bundler/plugins · https://bun.com/docs/runtime/plugins

---

## 20. Dev server, HMR and fullstack builds

| I need | API |
| --- | --- |
| A zero-config dev server for an SPA | `bun ./index.html` |
| Several pages | `bun ./index.html ./about.html` or `bun ./**/*.html` |
| Frontend and API in one process | an `.html` import as a route in `Bun.serve` |
| Browser logs in the terminal | `development: { hmr: true, console: true }` |
| A production build of the fullstack app | `bun build --target=bun --production --outdir=dist ./src/index.ts` (`BUN-BUILD-09`) |
| Keep a module's state across hot updates | `import.meta.hot.data` |
| Accept a hot update | `import.meta.hot.accept()` — full form (`BUN-BUILD-08`) |

```ts
import painel from "./painel.html";

Bun.serve({
  routes: {
    "/": painel,                                          // bundled and served
    "/api/pedidos": { GET: () => Response.json(listarPedidos()) },
  },
  development: process.env.NODE_ENV !== "production" && { hmr: true, console: true },
});
```

| | `development: true` | `development: false` |
| --- | --- | --- |
| Sourcemap | `SourceMap` header | off |
| Minification | off | on |
| HMR | on (unless `hmr: false`) | off |
| `.html` bundling | rebundled on every request | lazy on first request, cached in memory until restart |
| `Cache-Control` / `ETag` | — | sent |

- The docs mark both as unfinished: "The fullstack dev server is a work in progress" and "The HMR API is still a work in progress".
- `import.meta.hot`: `accept()`, `data`, `dispose()`, `on()`/`off()` work; `invalidate()` and `send()` are not implemented; `prune()` never calls its callback.
- `const hot = import.meta.hot; hot.accept()` breaks dead-code elimination: write `import.meta.hot.accept()` (`BUN-BUILD-08`).
- With HMR on, HTML routes and the HMR WebSocket answer only `localhost`, `*.localhost`, an IP address or the `hostname` given to `Bun.serve` (DNS-rebinding protection).
- The AOT fullstack build exists since Bun v1.2.17: `Bun.serve` then serves a prebuilt manifest.

Reference: https://bun.com/docs/bundler/fullstack · https://bun.com/docs/bundler/hot-reloading · https://bun.com/docs/bundler/html-static

---

## 21. Single executable

| I need | Command |
| --- | --- |
| One binary with the runtime inside | `bun build ./src/servidor.ts --compile --outfile ./servidor` |
| The docs' production flags | `--compile --minify --sourcemap` (add `--bytecode` for startup) |
| Build for another OS/arch | `--target=bun-linux-x64` (`BUN-BUILD-10`) |
| Alpine (musl) | `--target=bun-linux-x64-musl` / `bun-linux-arm64-musl` |
| No `.env` read by the binary at runtime | `--no-compile-autoload-dotenv` |

```bash
bun build ./src/servidor.ts --compile --minify --sourcemap --bytecode --outfile ./servidor
bun build ./src/servidor.ts --compile --target=bun-linux-x64 --outfile ./servidor   # cross-compile
```

```dockerfile
# Dockerfile — binary on a glibc base without Bun or node_modules (docs' example)
FROM oven/bun:1 AS build
WORKDIR /app
COPY . .
RUN bun install --frozen-lockfile
RUN bun build --compile --minify ./src/index.ts --outfile /server

FROM gcr.io/distroless/base-debian12
COPY --from=build /server /server
CMD ["/server"]
```

- `--compile` does not accept `--outdir` (use `--outfile`), `--public-path`, `--target=node`, `--target=browser` without HTML entrypoints, or `--no-bundle`. It accepts `--splitting` and plugins.
- `--sourcemap` embeds the map; `--bytecode` moves parsing to build time (the docs show `tsc` starting 2x faster) without obfuscating.
- The binary reads `.env` and `bunfig.toml` from where it runs by default; `tsconfig.json` and `package.json` are off. It does not set `NODE_ENV`.
- `FROM scratch` has no C library: the container ends with `exec /server: no such file or directory`.
- Choosing between § 21 and § 27 is choosing between "smaller image, one more build step" and "image with the runtime installed, deployed like a Node app".
- `node:sea` is 🔴; `--compile` is its replacement.

Reference: https://bun.com/docs/compiler/executables · https://bun.com/docs/bundler

---

## 22. Macros

| I need | API |
| --- | --- |
| Run a function at bundle time and inline the result | `import { f } from "./f.ts" with { type: "macro" }` |
| Compile a feature flag out | a macro returning `false` + `minify.syntax` |
| Turn all macros off | `--no-macros` (build error on use) |

```ts
// git.ts
export function hashDoCommit(): string {
  return Bun.spawnSync(["git", "rev-parse", "--short", "HEAD"]).stdout.toString().trim();
}
```

```ts
// index.ts
import { hashDoCommit } from "./git.ts" with { type: "macro" };
console.log(`build ${hashDoCommit()}`); // becomes a string literal in the bundle
```

- Arguments are statically known; a value computed at runtime is a build error (`BUN-BUILD-11`).
- Return values are serialized into the AST: JSON-compatible data, plus `Response` and `Blob` with special handling (`BUN-BUILD-11`).
- Macros run synchronously in the transpiler's visit phase, on a separate thread shared by all macros; they share nothing with the importing code (globals, `Bun.plugin()` registrations, `process.env` changes).
- Code inside `node_modules` cannot invoke a macro; your code can import one from a package.
- Dead-code elimination runs after the macro is inlined.
- The Macros page carries no experimental marking.

Reference: https://bun.com/docs/bundler/macros

---

## 23. Bun or Vite

| Situation | Choice | Why |
| --- | --- | --- |
| React SPA in production with Vite plugins (SVGR, i18n, bundle analysis, mdx) | **Vite** | the plugin does not exist in Bun's format |
| React app relying on mature HMR / Fast Refresh | **Vite** | Bun's HMR API is *work in progress* (§ 20) |
| Meta-framework (Next, Remix, SvelteKit, TanStack Start) | **the framework's bundler** | the build belongs to the framework |
| Landing page or small SPA without third-party plugins | **Bun** | `bun ./index.html`, no config |
| Server and client in one process | **Bun** | HTML import + AOT build → one artifact |
| CLI distributed as a binary | **Bun** | `--compile` |
| Server bundle to cut boot and image | **Bun** | `target: "bun"` + `--compile` |
| Library on npm | **Bun**, with a caveat | `packages: "external"`; `.d.ts` still from `tsc` |

### Tie-breaker for a React SPA with a small backend

| Question | If yes |
| --- | --- |
| Does the frontend depend on a Vite plugin other than Tailwind? | **Vite** |
| Would replacing Vite force someone to debug HMR during delivery week? | **Vite** |
| Is today's deploy two artifacts (static + server), and does it hurt (CORS, two pipelines)? | **Bun** |
| Will the backend grow, and do you want one artifact? | **Bun** |
| None of the above | **stay with Vite** — zero reversal cost |

- The cost of leaving Vite grows with the number of plugins; the gain of Bun grows with how much the server matters.
- `bun init --react` creates a React app with an API server: `bun dev` (hot reloading), `bun start` (one process), `bun run build` (static site).
- `--react-fast-refresh` exists in `bun build` and requires `--development`. Whether component state survives a hot update is not documented: test it in your project before switching.
- Vite under Bun: `bunx --bun vite` runs Vite's CLI on Bun instead of `node` (by default Bun respects the `node` shebang). The docs declare the mechanism, not a speed gain.
- `--bun` turning off automatic `.env` loading is deliberate: Vite's `loadEnv` then resolves `.env.{mode}` itself (§ 9).
- `--app` (Bun Bake) and `--react-compiler` are marked experimental.

Reference: https://bun.com/docs/guides/ecosystem/vite · https://bun.com/docs/guides/ecosystem/react · https://bun.com/docs/bundler/hot-reloading · https://bun.com/docs/bundler

---

## 24. Bun Shell

Bun Shell does not invoke `/bin/sh`: it is a bash reimplementation running in the Bun process, and every interpolated value is passed as one literal argument.

| I need | API |
| --- | --- |
| Run a command with a runtime value safely | `` await $`ls ${entrada}` `` (`BUN-SYS-01`) |
| Output as text / JSON / lines / Blob | `.text()` · `.json()` · `.lines()` · `.blob()` |
| No terminal echo | `.quiet()` (`.text()` already calls it) |
| Check the exit code instead of throwing | `.nothrow()` on that command (`BUN-SYS-04`) |
| Directory or env per command | `.cwd(path)` · `.env(obj)` |
| A `Response`, file or buffer as stdin | `` $`wc -l < ${resposta}` `` |
| A user value that could look like a flag | reject a leading `-`, or put it after `--` (`BUN-SYS-03`) |

```ts
import { $ } from "bun";

const entrada = "relatorio.pdf; rm -rf /";
await $`ls ${entrada}`;            // looks for a file literally named "relatorio.pdf; rm -rf /"

const versao = await $`git rev-parse --short HEAD`.cwd(repo).text();

const { exitCode, stderr } = await $`bun test`.cwd(repo).nothrow().quiet();
if (exitCode !== 0) throw new Error(`testes falharam:\n${stderr.toString()}`);

const resposta = await fetch("https://exemplo.com/dados.csv");
const linhas = await $`wc -l < ${resposta}`.text();

// argument injection guard (BUN-SYS-03)
if (!/^[\w./-]+$/.test(branch) || branch.startsWith("-")) throw new Error("nome de branch inválido");
await $`git ls-remote origin ${branch}`;
await $`grep -e ${padrao} -- ${arquivo}`;   // value after the -- separator
```

- A non-zero exit throws a `ShellError` with `exitCode`, `stdout`, `stderr`. `$.nothrow()` / `$.throws(false)` change the process-wide default, so every later command needs its own check (`BUN-SYS-04`).
- Without `.env()`, commands inherit `process.env`; `$.cwd()` / `$.env()` change the defaults.
- Redirection: `<`, `>`, `>>`, `2>`, `&>`, `2>&1`, `1>&2`, to and from `Buffer`/TypedArray, `Bun.file(path)` and `Response` (input). Pipes and `$(...)` work.
- Cross-platform builtins (no `rimraf`/`cross-env`): `cd`, `ls`, `rm`, `echo`, `pwd`, `bun`, `cat`, `touch`, `mkdir`, `which`, `mv`, `exit`, `true`, `false`, `yes`, `seq`, `dirname`, `basename`.
- Where the protection ends: a shell you open yourself (`` $`bash -c "echo ${x}"` ``, `BUN-SYS-02`), and a target program reading a value as its own flag (`--upload-pack=…` for `git`, `BUN-SYS-03`).
- `$.escape(str)` exposes the escaping; `{ raw: "…" }` turns it off on purpose.

Reference: https://bun.com/docs/runtime/shell

---

## 25. FFI and Workers

| I need | API |
| --- | --- |
| Native code in production | a Node-API module (`BUN-SYS-05`) |
| Native code in a prototype or benchmark | `bun:ffi` `dlopen` |
| Compile and run C at runtime | `cc()` from `bun:ffi` (experimental) |
| A callback that crosses threads | `new JSCallback(fn, { threadsafe: true, … })` (experimental) |
| CPU work on another thread | `new Worker("./tarefa.ts")` (experimental) |
| Trace id inside a Worker | send it in the message (`BUN-SYS-06`) |

```ts
import { dlopen, FFIType, suffix } from "bun:ffi";

// suffix is "dylib" | "so" | "dll" depending on the platform
const { symbols } = dlopen(`libminhalib.${suffix}`, {
  somar: { args: [FFIType.i32, FFIType.i32], returns: FFIType.i32 },
});
symbols.somar(1, 2);
```

```ts
const worker = new Worker("./workers/relatorio.ts", {
  preload: ["./instrumentacao.ts"], // runs before the worker's code
  smol: true,                       // less memory, slower
});

worker.postMessage({ pedidoId, traceId }); // queued until the worker's script has run
worker.onmessage = (e) => salvarRelatorio(e.data);
worker.addEventListener("error", (e) => console.error(e.message));
```

- The FFI page opens with: "`bun:ffi` is **experimental**, with known bugs and limitations. Do not rely on it in production." It points to Node-API as the stable path.
- `dlopen`, `linkSymbols`, `CFunction` and `JSCallback` are implemented inside JavaScriptCore; hot call sites compile to direct native calls.
- `Worker` is "still experimental (particularly for terminating workers)". It accepts TS/JSX, needs no `{ type: "module" }`, and resolves the specifier relative to the project root.
- Messages sent before the worker's script ran are queued, and dropped if the script installed no handler.
- `AsyncLocalStorage` context does not cross into `MessagePort`, `BroadcastChannel` or `Worker` events (§ 26).

```
Do I need to call native code?
├── an npm package already ships a binding → use the package (Node-API works)
├── it goes to production                  → write a Node-API module
└── a prototype, script or benchmark       → bun:ffi
```

Reference: https://bun.com/docs/runtime/ffi · https://bun.com/docs/runtime/c-compiler · https://bun.com/docs/runtime/node-api · https://bun.com/docs/runtime/workers

---

## 26. Node.js compatibility

The docs' promise: "If a package works in Node.js but doesn't work in Bun, we consider it a bug in Bun." The matrix is measured against **Node.js v26**.

| Symbol | What the docs mean | What it means for you |
| --- | --- | --- |
| 🟢 | fully implemented, often with the share of Node's test suite that passes | use it, but read the named caveat |
| 🟡 | partially implemented, with the gaps named | imports and runs the happy path; fails in the named condition |
| 🔴 | not implemented, with a replacement named | fails at once |

Among `node:*` modules, only `node:sea` is 🔴. The risk of a migration is partial behavior, not a missing module.

| I need | Action |
| --- | --- |
| The `node:*` list of my code | `rg -o --no-filename 'node:[a-z_]+' src \| sort -u` |
| The legacy unprefixed imports | the `rg -e 'from .(fs\|crypto\|…).'` pattern below |
| The list of my dependencies | the same `rg` over `node_modules` (`BUN-SYS-07`) |
| Who brought a package in | `bun why <pkg>` |
| A verdict per module | the 🟡 rows below, then the official page |

```bash
# 1. your code: explicit node:* specifiers
rg -o --no-filename 'node:[a-z_]+' src | sort -u

# 1b. legacy names without prefix (the dot matches either quote)
rg -n -e 'from .(assert|async_hooks|buffer|child_process|cluster|crypto|dgram|dns|events|fs|http|http2|https|module|net|os|path|perf_hooks|readline|stream|timers|tls|tty|url|util|v8|vm|worker_threads|zlib).' src

# 2. dependencies, transitive included — the step nobody does
rg -o --no-filename 'node:[a-z_]+' node_modules | sort -u

# 3. for each 🟡 module from step 2, find who brought the package in
bun why <pacote>
```

- `rg` over `node_modules` yields candidates, not proof: it misses `require(variable)` and native addons, and matches comments and dead branches.
- `bun why` explains why a package is installed; it does not list `node:*` modules.

### 🟢 with a caveat that breaks libraries

| Module | Caveat |
| --- | --- |
| `node:console` | Bun writes straight to the file descriptors: replacing `process.stdout.write` does not capture output |
| `node:buffer` | one `Buffer` is capped at 4 GiB |
| `node:http` | `http.Server` does not extend `net.Server`; `listen(handle)` and `ipv6Only` are ignored |
| `node:stream` | `isReadable`/`isWritable`/`isErrored`/`Readable.isDisturbed` understand Node streams only |
| `node:path` | `matchesGlob()` uses `Bun.Glob` semantics (`*` matches dotfiles, no extglob) |
| `node:fs` | `Stats` lacks the `Temporal.Instant` getters |
| `node:util` | `diff`, `transferableAbortSignal`, `transferableAbortController` missing |

### 🟡 partial — the missing part matters

| Module | What is missing, and the symptom |
| --- | --- |
| **`node:crypto`** | BoringSSL: no `ed448`, `x448`, `rsa-pss`, `dsa`, `ml-kem-512` keys; no EC curve beyond P-224/256/384/521 (**no `secp256k1`**); no CCM, OCB, XTS, `chacha20-poly1305`; `setEngine()` throws. `argon2()`/`argon2Sync()` are implemented → **breaks secp256k1 signing** (`BUN-SYS-08`) |
| **`node:async_hooks`** | `AsyncLocalStorage`/`AsyncResource` work; `createHook`, `executionAsyncId`, `triggerAsyncId`, `executionAsyncResource` are stubs, ids always `0`; context does not reach `MessagePort`/`BroadcastChannel`/`Worker` → **hook-based APM sees nothing** (`BUN-SYS-09`, `BUN-SYS-06`) |
| **`node:tls`** | no OCSP stapling (`requestOCSP`), no server `newSession`/`resumeSession` events; `renegotiate()` always fails; `pskCallback` up to TLS 1.2 only |
| **`node:https`** | `https.Server` extends `tls.Server` with `SNICallback`, `addContext()`, `setSecureContext()`; request sockets are `TLSSocket`s; what `node:tls` lacks is missing here too |
| **`node:child_process`** | `serialization: "advanced"` only between Bun processes → JSON for Bun↔Node IPC (`BUN-SYS-10`); a child's `stdout` cannot be another's `stdio` |
| **`node:cluster`** | `node:http`/`node:https` servers in workers on a fixed port bind on their own → HTTP balancing only on Linux (`SO_REUSEPORT`); "implemented but not battle-tested" |
| **`node:perf_hooks`** | `eventLoopUtilization()` always zeros; no `gc`/`dns`/`resource` entries; `nodeTiming` placeholder → **event-loop dashboards lie** (`BUN-SYS-09`) |
| **`node:v8`** | `serialize`/`deserialize` use JavaScriptCore's format → payloads do not cross Node↔Bun |
| **`node:module`** | `module.register`, `module._load` are no-ops (use `Bun.plugin`); `findSourceMap` returns `undefined` → **loader hooks do not run** |
| **`node:worker_threads`** | `resourceLimits`, `trackUnmanagedFds` ignored; `eventLoopUtilization()` stub |
| **`node:test`** | partial; use `bun:test` — see [Bun Test](bun-test.md) |
| `node:domain`, `node:wasi`, `node:inspector`, `node:repl`, `node:process` | partial, with gaps on the page |

### `process` and web globals

- `process.title` is a no-op on macOS and Linux; `getActiveResourcesInfo()`/`_getActiveHandles()` return empty arrays; `process.report.writeReport()` writes nothing.
- `structuredClone`: only `ArrayBuffer` and `MessagePort` transfer; a cloned `Error` loses its `cause`. Web streams cannot be transferred.
- `Request`: `keepalive` and `duplex` missing; `credentials`, `integrity`, `referrer`, `referrerPolicy` are accepted and ignored.
- 🔴 globals: `Storage`/`localStorage`/`sessionStorage`, `QuotaExceededError`.

Reference: https://bun.com/docs/runtime/nodejs-compat · https://bun.com/docs/pm/cli/why

---

## 27. Containers and graceful shutdown

| I need | Action |
| --- | --- |
| Official image | `oven/bun` (tags at hub.docker.com/r/oven/bun/tags) |
| Reproducible, lean dependencies | `bun install --frozen-lockfile --production` in the release stage (`BUN-SYS-12`) |
| Non-root | `USER bun` — the user exists in the image (`BUN-SYS-12`) |
| Configuration from the orchestrator only | `ENTRYPOINT [ "bun", "run", "--no-env-file", "index.ts" ]` (`BUN-SYS-12`) |
| Signals reach the process | exec form (JSON array), not shell form |
| Clean shutdown | `SIGTERM`/`SIGINT` listener → drain → `process.exit()` (`BUN-SYS-11`) |
| Slower heap growth | `--smol` (more frequent GC; not a "container mode") |
| No image with `node_modules` | `--compile` — § 21 |

```dockerfile
# Adapted from the docs' Dockerfile: four stages; --no-env-file added (BUN-SYS-12)
FROM oven/bun:1 AS base
WORKDIR /usr/src/app

# dependencies in a separate, cached stage: two installs
FROM base AS install
RUN mkdir -p /temp/dev
COPY package.json bun.lock /temp/dev/
RUN cd /temp/dev && bun install --frozen-lockfile

RUN mkdir -p /temp/prod
COPY package.json bun.lock /temp/prod/
RUN cd /temp/prod && bun install --frozen-lockfile --production

# full source + devDependencies: tests and build run here
FROM base AS prerelease
COPY --from=install /temp/dev/node_modules node_modules
COPY . .
ENV NODE_ENV=production
RUN bun test
RUN bun run build

# final image: production dependencies + what prerelease produced
FROM base AS release
COPY --from=install /temp/prod/node_modules node_modules
COPY --from=prerelease /usr/src/app/index.ts .
COPY --from=prerelease /usr/src/app/package.json .

USER bun
EXPOSE 3000/tcp
ENTRYPOINT [ "bun", "run", "--no-env-file", "index.ts" ]
```

- Keep all four stages: `release` copies from `prerelease`; cutting it breaks `COPY --from=prerelease`.
- Pair it with a `.dockerignore` that lists `node_modules`, `.git`, `Dockerfile*`, `.vscode` and `.env`.
- Shell-form `CMD bun index.ts` makes `/bin/sh -c` PID 1, and per Docker's reference the process does not receive Unix signals; the `SIGTERM` listener never runs.

### Graceful shutdown

```ts
const server = Bun.serve({ routes: { "/": () => new Response("ok") } });

async function desligar(sinal: string) {
  console.log({ msg: "shutdown iniciado", sinal });
  await server.stop();          // stops accepting; resolves when in-flight requests finish
  await sql.close({ timeout: 5 });
  process.exit(0);              // the listener suppressed the signal's default exit (BUN-SYS-11)
}

process.on("SIGTERM", () => desligar("SIGTERM")); // orchestrator
process.on("SIGINT", () => desligar("SIGINT"));   // Ctrl+C
```

```ts
// node:http (Express, Fastify, …): same structure, server.close() in the middle
import { createServer } from "node:http";
const server = createServer(app);

function desligar(sinal: string) {
  console.log({ msg: "shutdown iniciado", sinal });
  server.close(async () => {
    await sql.close({ timeout: 5 });
    process.exit(0);
  });
}

process.on("SIGTERM", () => desligar("SIGTERM"));
process.on("SIGINT", () => desligar("SIGINT"));
```

- Without a listener, `beforeExit` and `exit` are not emitted when a signal kills the process, and in-flight connections are cut.
- With a listener and no `process.exit()`, the process stays alive until the orchestrator's `SIGKILL` — a container that takes exactly the grace period to die.
- `await server.stop()` is a `Bun.serve` API; the listener and `process.exit()` hold for any server under Bun.
- `server.closeIdleConnections()`/`closeAllConnections()` under Bun are not mentioned by the matrix; measure before relying on them.
- What to do with an existing `node:http` server (keep, wrap, migrate) is decided in `Backend no runtime Bun`.

Reference: https://bun.com/docs/guides/ecosystem/docker · https://bun.com/docs/guides/process/os-signals · https://bun.com/docs/runtime/environment-variables · https://bun.com/docs/runtime · https://docs.docker.com/reference/dockerfile/

---

## 28. Rules

Rules citable by ID. A skill, review prompt or PR comment cites `BUN-RT-03` without repeating the text. `MUST` / `NEVER` are normative: a violation is a bug, not style. IDs are never renumbered.

### 28.1 Invariants of the single binary (BUN-CORE)

| ID | Rule | Topic |
| --- | --- | --- |
| `BUN-CORE-01` | Code that uses the `Bun` global **MUST** run under the `bun` process — not under `node`, nor under a CLI with a `node` shebang without `--bun`. | § 2, § 5 |
| `BUN-CORE-02` | A Bun project **MUST** have explicit type checking in CI (`tsc --noEmit`) — the runtime transpiles without checking types. | § 7, § 14 |
| `BUN-CORE-03` | A PR that adds `jest`, `ts-node`, `nodemon` or `dotenv` to `package.json` **MUST** state in its body why the built-in equivalent does not serve — the binary covers all four without caveat. **The bundler is not under this rule:** there is a real trade-off there, decided in [§ 23](#23-bun-or-vite). | § 2, § 23 |
| `BUN-CORE-04` | A module with top-level `await` is **NEVER** loaded with `require()`. | § 7 |
| `BUN-CORE-05` | A claim about Node.js compatibility **MUST** be checked against the official compatibility page — "works in Node" is not evidence. | § 26 |
| `BUN-CORE-06` | Automation (script, CI, Dockerfile) **MUST** use `bun run <script>` in its explicit form; the short form `bun <script>` loses to a built-in command of the same name. | § 5, § 6 |
| `BUN-CORE-07` | A **runtime** flag (`--watch`, `--hot`, `--bun`, `--preload`/`-r`, `--no-env-file`) **MUST** come before the subcommand — `bun --preload ./setup.ts run ./index.ts`. A **subcommand** flag (`--filter`, `--frozen-lockfile`, `--production`, `--coverage`) comes after it — `bun install --filter './packages/api'`. A flag placed **after the script or package name** is **NEVER** Bun's: there it is passed through to the target. | § 6 |

### 28.2 Runtime and APIs (BUN-RT)

| ID | Rule | Topic |
| --- | --- | --- |
| `BUN-RT-01` | A **directory** operation (`mkdir`, `readdir`, `rm`, `stat`) **MUST** use `node:fs` — `Bun.file`/`Bun.write` only deal with file content. | § 8 |
| `BUN-RT-02` | `Bun.file(path)` is **NEVER** treated as a read — the reference is lazy; nothing is read until `.text()`/`.json()`/`.bytes()`/`.stream()`. | § 8 |
| `BUN-RT-03` | File existence **MUST** be checked with `await file.exists()` — `size === 0` is also the value of a nonexistent file. | § 8 |
| `BUN-RT-04` | A `FileSink` **MUST** be closed with `.end()` (or untied with `.unref()`) — without that the process does not exit. | § 8 |
| `BUN-RT-05` | A production secret **NEVER** comes from a `.env` file loaded by the runtime. | § 9 |
| `BUN-RT-06` | An environment variable **MUST** be validated at startup; the type declared through interface merging is **NEVER** treated as a guarantee of presence. | § 9 |
| `BUN-RT-07` | A literal `$` in a `.env` value **MUST** be escaped with `\` — Bun expands variables by default. | § 9 |
| `BUN-RT-08` | An HTTP server handler **NEVER** calls `Bun.spawnSync` nor a `*Sync` API from `node:fs` — it blocks the event loop of the whole process. | § 8, § 10 |
| `BUN-RT-09` | A subprocess of unguaranteed duration **MUST** receive a `timeout` or a `signal`. | § 10 |
| `BUN-RT-10` | A password **MUST** be handled with `Bun.password`; `Bun.hash` **NEVER** touches a password, token or secret — it is a non-cryptographic hash. | § 11 |
| `BUN-RT-11` | `--hot` is **NEVER** used where the result depends on clean state (tests, jobs, initialization checks) — in those cases, `--watch`. | § 6 |
| `BUN-RT-12` | Production execution **MUST** have `node_modules` present or run with `--no-install` — without that, auto-install resolves dependencies from the network at runtime. | § 7 |

### 28.3 Package manager (BUN-PKG)

| ID | Rule | Topic |
| --- | --- | --- |
| `BUN-PKG-01` | `bun.lock` **MUST** be versioned in the repository. | § 14 |
| `BUN-PKG-02` | Installation in CI **MUST** be `bun ci` or `bun install --frozen-lockfile` — plain `bun install` rewrites the lockfile and does not fail on divergence. | § 14 |
| `BUN-PKG-03` | A PR that adds an entry to `trustedDependencies` **MUST** contain, in its body, the output of `bun pm untrusted` showing the authorized command — without that artifact, the PR is rejected. | § 15 |
| `BUN-PKG-04` | Declaring `trustedDependencies` **MUST** re-include the packages from the default list that are still needed — the declared list **replaces** the default. | § 15 |
| `BUN-PKG-05` | `--production` is **NEVER** treated as cleanup — it does not remove `devDependencies` already present in `node_modules`; use `bun prune --production`. | § 14 |
| `BUN-PKG-06` | A dependency version shared by more than one package of the monorepo **MUST** come from a catalog, not be repeated in each `package.json`. | § 17 |
| `BUN-PKG-07` | `catalog:` **NEVER** reaches a published package — publishing **MUST** go through `bun publish` or `bun pm pack`. | § 17 |
| `BUN-PKG-08` | `overrides`/`resolutions` **MUST** be in the root `package.json` — Bun ignores those declared in a workspace. | § 18 |
| `BUN-PKG-09` | Editing a package in `node_modules/` **MUST** be preceded by `bun patch <pkg>`; direct editing corrupts the global cache. | § 18 |
| `BUN-PKG-10` | A project whose build depends on the `node_modules` layout **MUST** declare `linker` explicitly in `bunfig.toml` — the default varies with `configVersion` and with the presence of workspaces. | § 16 |
| `BUN-PKG-11` | A `bunx` invocation in CI or in a versioned script **MUST** pin the package version, or the package **MUST** be a devDependency called through `bun run`. | § 5, § 18 |
| `BUN-PKG-12` | The root `package.json` of a monorepo **MUST** declare `"private": true`, and **NEVER** list a dependency that some package imports — only tooling the repository runs. | § 17 |

### 28.4 Bundler and build (BUN-BUILD)

| ID | Rule | Topic |
| --- | --- | --- |
| `BUN-BUILD-01` | A build script **MUST** let the `AggregateError` from `Bun.build` propagate (or exit with a non-zero code) — a broken build **NEVER** ends in success. | § 19 |
| `BUN-BUILD-02` | `define` values **MUST** be produced by `JSON.stringify` — the option inlines the text literally. | § 19 |
| `BUN-BUILD-03` | `target` **MUST** be declared explicitly in every production build — the default (`"browser"`, or `"bun"`/`"node"` by shebang/format) changes resolution silently. | § 19 |
| `BUN-BUILD-04` | Code that uses `Bun.*` or `bun:*` **NEVER** is bundled with `target: "node"` — there is no polyfill; the failure appears only at runtime. | § 19 |
| `BUN-BUILD-05` | A library published to a registry **MUST** be bundled with `packages: "external"` — a bundled dependency duplicates code and breaks deduplication in the consumer. | § 19 |
| `BUN-BUILD-06` | A production browser bundle **NEVER** uses `sourcemap: "inline"` — use `"external"` and send the map to the error collector. | § 19 |
| `BUN-BUILD-07` | The `filter` of `onLoad`/`onResolve` **MUST** be anchored on the intended extension or namespace — a wide filter runs the callback for every module in the graph. | § 19 |
| `BUN-BUILD-08` | `import.meta.hot` APIs **MUST** be called in the full form `import.meta.hot.x()`, without going through a variable or argument — otherwise elimination in production breaks. | § 20 |
| `BUN-BUILD-09` | A fullstack app deploy **MUST** use an AOT build (`bun build --target=bun --production`) or `development: false`; the dev server **NEVER** serves production. | § 20 |
| `BUN-BUILD-10` | A `--compile` binary for deploy **MUST** declare `--target=bun-<os>-<arch>` when the build machine differs from the destination — cross-compile is not inferred. | § 21 |
| `BUN-BUILD-11` | A macro **NEVER** receives an argument whose value depends on runtime, and **MUST** return only serializable values (JSON, `Response` or `Blob`). | § 22 |

### 28.5 Shell, FFI, Node compatibility and deploy (BUN-SYS)

| ID | Rule | Topic |
| --- | --- | --- |
| `BUN-SYS-01` | An external command with a runtime value **MUST** use `Bun.$` interpolation; `child_process.exec` with a concatenated string **NEVER** in new code. | § 24 |
| `BUN-SYS-02` | A value from external input **NEVER** is interpolated inside a `sh -c` / `bash -c` launched through `Bun.$` — the escaping guarantees do not hold there. | § 24 |
| `BUN-SYS-03` | A runtime argument passed to an external program **MUST** be rejected when it starts with `-`, or be preceded by the `--` separator on the command line — without one of the two guards, the value is delivered safely and the target program obeys it as a flag. | § 24 |
| `BUN-SYS-04` | `$.nothrow()` / `$.throws(false)` **NEVER** is called at application global scope — use `.nothrow()` on the specific command. | § 24 |
| `BUN-SYS-05` | `bun:ffi` and `cc()` **NEVER** enter a production path — the doc declares them experimental and recommends Node-API. | § 25 |
| `BUN-SYS-06` | Tracing context (trace id, request id) **MUST** be sent explicitly in the message to the `Worker` — `AsyncLocalStorage` does not cross the boundary. | § 25 |
| `BUN-SYS-07` | A migration from Node **MUST** enumerate the `node:*` modules used by the code **and by the transitive dependencies** (grep in the source and in `node_modules`, `bun why` to find who brought each one in) and check each one against the official matrix — 🟡 means "imports and runs the happy path", not "compatible". | § 26 |
| `BUN-SYS-08` | Code that depends on `secp256k1`, `argon2`, `ed448`/`x448` or the CCM/OCB/XTS/`chacha20-poly1305` ciphers **NEVER** assumes `node:crypto` on Bun — BoringSSL does not have them. | § 26 |
| `BUN-SYS-09` | Observability **NEVER** relies on `createHook`, `executionAsyncId` or `eventLoopUtilization()` on Bun — they are stubs that return `0`. Use `AsyncLocalStorage`, which is implemented. | § 26 |
| `BUN-SYS-10` | IPC between a Bun process and a Node process **MUST** use JSON serialization — `serialization: "advanced"` only works between Bun processes. | § 26 |
| `BUN-SYS-11` | A containerized service **MUST** register a `SIGTERM` (and `SIGINT`) listener that drains the server — `await server.stop()` on `Bun.serve`, `server.close()` on `node:http` — and **MUST** finish by calling `process.exit()`: without the listener, `beforeExit`/`exit` are not emitted and in-flight connections are cut; with the listener and without the `process.exit()`, the signal's default exit is **suppressed** and the process only dies on the orchestrator's `SIGKILL`. | § 27 |
| `BUN-SYS-12` | A production image **MUST** install with `bun install --frozen-lockfile --production`, **MUST** run as `USER bun` and **MUST** receive configuration from the orchestrator's environment, with `--no-env-file` in the `ENTRYPOINT` — a `.env` file **NEVER** goes into the image. | § 27 |

### 28.6 Critical rules of neighboring families

These families are defined elsewhere; the rows below travel with this doc because their violation is silent, a security matter, or against the Node habit. The HTTP and data notes live outside this repository.

| ID | Rule | Defined in |
| --- | --- | --- |
| `BUN-TEST-02` | `spyOn` **MUST** have guaranteed restoration (`mock.restore()` in `afterEach` or in the preload) — without it the spy leaks into the following tests. | [Bun Test](bun-test.md) |
| `BUN-TEST-03` | `mock.module()` is **NEVER** undone by `mock.restore()`; a module mock **MUST** be registered in `--preload` or treated as global state of the test process. | [Bun Test](bun-test.md) |
| `BUN-TEST-05` | `--update-snapshots` (`-u`) **NEVER** appears in the CI test command, and the `__snapshots__/` directory **MUST** be versioned — a snapshot outside the repository is not an assertion. | [Bun Test](bun-test.md) |
| `BUN-TEST-06` | A test whose assertion lives in a `catch`, a callback or a conditional branch **MUST** declare `expect.assertions(n)` or `expect.hasAssertions()`. | [Bun Test](bun-test.md) |
| `BUN-TEST-09` | A test that depends on state left by **another file** **MUST** be fixed by moving the setup into the file itself — `test.serial` **NEVER** solves this (it sequences within the file) and no flag restores the shared global under `--isolate`; detection is `bun test --randomize`. | [Bun Test](bun-test.md) |
| `BUN-TEST-27` | `coverageThreshold` **MUST** be accompanied by the `text` reporter enabled in every run outside `--parallel` — with only `--coverage-reporter=lcov` the process exits `0` even below the threshold. | [Bun Test](bun-test.md) |
| `BUN-TEST-28` | `coverageThreshold` **NEVER** depends on the `statements` key — it is accepted and **not** enforced; the real gate is `lines` and `functions`. | [Bun Test](bun-test.md) |
| `BUN-HTTP-01` | A new server **MUST** declare its routes in `routes`, and `fetch` **NEVER** contains manual routing by `URL(req.url).pathname` — with a single named exception: the `fetch` that exists only to call `server.upgrade` (§ 5), because the doc documents the WebSocket upgrade only inside `fetch`. | `Bun - HTTP e Servidor` |
| `BUN-HTTP-04` | A streaming or SSE response **MUST** call `server.timeout(req, 0)` — the default `idleTimeout` of 10 s closes the connection mid-response, and the global set to `0` does not replace the call — and each SSE event **MUST** end in `\n\n`, because the blank line is what dispatches the event on the client. | `Bun - HTTP e Servidor` |
| `BUN-HTTP-07` | WebSocket authentication and authorization **MUST** happen before `server.upgrade` — after the `101` there is no HTTP response to refuse with. | `Bun - HTTP e Servidor` |
| `BUN-HTTP-10` | `development` is **NEVER** turned on in production in **either** of the two forms the option accepts — neither the boolean `true`, nor the object (`{ hmr, console }`, which also turns on development mode) — and the `error` handler **NEVER** includes `error.stack` in the response body. | `Bun - HTTP e Servidor` |
| `BUN-DATA-01` | `new Database(...)` **MUST** be opened with `strict: true`, and with `safeIntegers: true` when any column may exceed 2^53 — the defaults do not throw on a missing parameter and truncate large integers silently. | `Bun - Dados e Persistência` |
| `BUN-DATA-03` | A runtime value **NEVER** enters SQL by concatenation or by a template string outside the `sql` tag — it **MUST** be a parameter (`$name`/`?` in `bun:sqlite`, `${}` inside the tagged template of `Bun.sql`). | `Bun - Dados e Persistência` |
| `BUN-DATA-07` | Inside `sql.begin`, every query **MUST** be issued through the `tx` received — the global `sql` uses another connection from the pool and stays outside the transaction. | `Bun - Dados e Persistência` |
| `BUN-DATA-09` | A connection to a remote database **MUST** declare `ssl` explicitly — the default of `Bun.sql` is `"disable"`. | `Bun - Dados e Persistência` |
| `BUN-DATA-12` | A query result that crosses the HTTP boundary **MUST** go through schema validation — the driver returns `any` typed by declaration, not by verification. | `Bun - Dados e Persistência` |

### 28.7 Where each family lives

| Family | Defined in | Count |
| --- | --- | --- |
| `BUN-CORE-*` | this doc, § 28.1 | 7 |
| `BUN-RT-*` | this doc, § 28.2 | 12 |
| `BUN-PKG-*` | this doc, § 28.3 | 12 |
| `BUN-BUILD-*` | this doc, § 28.4 | 11 |
| `BUN-SYS-*` | this doc, § 28.5 | 12 |
| `BUN-TEST-*` | [Bun Test](bun-test.md) | — |
| `BUN-HTTP-*` | `Bun - HTTP e Servidor` | 12 |
| `BUN-DATA-*` | `Bun - Dados e Persistência` | 12 |

---

## 29. Antipatterns

| Antipattern | Why it fails | Fix |
| --- | --- | --- |
| `if (Bun.file(p).size > 0)` to test existence | a missing file also has size `0` | `await Bun.file(p).exists()` — `BUN-RT-03` |
| Using `Bun.file(p)` as the content | it is a lazy reference; nothing was read | `await Bun.file(p).text()` — `BUN-RT-02` |
| `writer.write()` in a loop without `.end()` | the process waits for the `FileSink`; the script "hangs at the end" | `await writer.end()` or `.unref()` — `BUN-RT-04` |
| `readFileSync`/`spawnSync` in a `Bun.serve` handler | blocks every connection | `Bun.file().text()` / `Bun.spawn` — `BUN-RT-08` |
| `Bun.spawn` of an external command without a deadline | a hung child keeps the parent alive | `{ timeout, killSignal }` or `{ signal }` — `BUN-RT-09` |
| `Bun.hash(senha)` or unsalted sha256 for a password | non-cryptographic or brute-forceable | `Bun.password` — `BUN-RT-10` |
| Unescaped `$` in a `.env` password | expansion truncates the value | `\$` — `BUN-RT-07` |
| `bun --hot` for the test suite | preserved globals mask setup failures | `--watch` — `BUN-RT-11` |
| Image without `node_modules`, "Bun resolves it" | network install at runtime, maybe `latest` | copy `node_modules`, `--no-install` — `BUN-RT-12` |
| `bun run dev --watch` / `bun run ./index.ts --preload ./x.ts` | the flag goes to the script | flag right after `bun` — `BUN-CORE-07` |
| Alias only in `vite.config.ts` `resolve.alias` | Bun does not read it | `compilerOptions.paths` — § 7 |
| Branching on `import.meta.env.DEV` in shared code | Vite-injected; not provided under `bun run` | config by prop or module — § 9 |
| `bun install` as the CI command | rewrites the lockfile, passes on divergence | `bun ci` — `BUN-PKG-02` |
| `bun.lock` in `.gitignore` | `--frozen-lockfile` installs without failing | commit it — `BUN-PKG-01` |
| `bun pm trust --all` to "unblock the install" | runs every blocked script unread | `bun pm untrusted`, trust one by one — `BUN-PKG-03` |
| `trustedDependencies: ["meu-pacote"]` alone | replaces the built-in list (`sharp`, `esbuild`) | re-include — `BUN-PKG-04` |
| `--production` to shrink an existing `node_modules` | removes nothing already there | `bun prune --production` — `BUN-PKG-05` |
| `overrides` in a workspace | ignored without error | root `package.json` — `BUN-PKG-08` |
| Editing `node_modules/<pkg>` before `bun patch <pkg>` | may edit the global cache | `bun patch <pkg>` first — `BUN-PKG-09` |
| Migrating a single-package app from pnpm without `linker` | born `hoisted`; phantom dependencies return | `linker = "isolated"` — `BUN-PKG-10` |
| `bunx <tool>` without a version in CI | unlocked code with the runner's permissions | pin it — `BUN-PKG-11` |
| `try { await Bun.build(...) } catch {}` | broken artifact, green CI | let it propagate — `BUN-BUILD-01` |
| `define: { API_URL: "https://api.exemplo.com" }` | inlined as invalid code | `JSON.stringify` — `BUN-BUILD-02` |
| `target: "node"` for code using `Bun.serve` | no polyfill; fails at runtime | `target: "bun"` — `BUN-BUILD-04` |
| `sourcemap: "inline"` in a browser bundle | ships the source to every visitor | `"external"` — `BUN-BUILD-06` |
| `bun build --compile --outdir dist` | not accepted with `--compile` | `--outfile` — § 21 |
| `child_process.exec("ls " + entrada)` | `/bin/sh` re-parses; `;` splits commands | `` $`ls ${entrada}` `` — `BUN-SYS-01` |
| `$.nothrow()` at boot | every later failure becomes silent | per-command `.nothrow()` — `BUN-SYS-04` |
| "I checked the `node:*` I import" | the breaking `node:crypto` is in a dependency | scan `node_modules` — `BUN-SYS-07` |
| Dashboard on `eventLoopUtilization()` | always zeros on Bun | own metric — `BUN-SYS-09` |
| `SIGTERM` listener without `process.exit()` | the container dies on `SIGKILL` after the grace period | `process.exit()` — `BUN-SYS-11` |
| Shell-form `CMD bun index.ts` | `/bin/sh` is PID 1; signals do not reach Bun | exec form — `BUN-SYS-11` |
| `ENTRYPOINT` without `--no-env-file` | a leaked `.env` overrides the orchestrator | `bun run --no-env-file` — `BUN-SYS-12` |
| `--smol` to "fit the container" | raises GC frequency; heap already follows cgroups | adjust the limit — § 27 |

---

## 30. Skill contract

How a Bun skill consumes this doc.

### What a skill loads

```
ALWAYS:    bun.md § 2 (mental model), § 3 (import boundaries),
           § 5 (decision trees), § 28 (rules)

BY TASK:   the topic section § 4 names for the API the task touches:
           runtime/files/env/processes → § 6–§ 13
           package.json, lockfile, CI, monorepo → § 14–§ 18
           bundling, dev server, binary → § 19–§ 23
           shell, native, Node port, container → § 24–§ 27

TESTS:     Bun Test (bun-test.md) — not this doc

NODE→BUN MIGRATION:
           § 2 + § 5 ("I came from Node") + § 26 + the topic of each
           surface the app uses

NEVER:     inventing a signature, flag or default. What is not here is
           checked on bun.com/docs before use — § 4 is a routing index,
           not an allow-list.
```

### How to cite

A finding cites the rule ID and the section heading, without paraphrasing the rule:

> `BUN-PKG-04` — `trustedDependencies` declared without re-including `sharp`, which was on the default list. Its install scripts stopped running. See bun.md § 15, "Lifecycle scripts and trustedDependencies".

Section numbers can move; the ID and the heading are the stable pair.

### Invariants a skill enforces

1. **Verify before asserting.** An API absent from § 4 was not verified here: check bun.com/docs and update this doc.
2. **The source wins.** A divergence between this doc and bun.com/docs is a bug in this doc.
3. **Confirm the installed version.** `bun --version` before assuming a recent flag (§ 32).
4. **Portability is a decision.** Writing `Bun.*` decides that the file runs on Bun only (`BUN-CORE-01`).
5. **Type checking is a separate step.** Nothing that "runs" is verified without a type check (`BUN-CORE-02`).
6. **Install security is not convenience.** `trustedDependencies` and the linker are reviewed as security decisions (`BUN-PKG-03`, `BUN-PKG-04`).

### When creating a new Bun skill

Derive it from the sections it needs (always § 2, § 3, § 5 and the rows of § 28 it enforces, plus its topic sections), and record at the top of the skill which sections are its source, so a doc update propagates. A test-focused skill derives from [Bun Test](bun-test.md).

---

## 31. Bridges to the stack

Bun touches the frontend stack (`React.js`, `TanStack Query`, `TanStack Router`, `Tailwind CSS`, `TypeScript`) at the points below, and replaces `Node.js` as the runtime.

| Problem | Raw primitive | What to use in the stack |
| --- | --- | --- |
| Run the **server** in dev, with reload | `nodemon` + `ts-node` | `bun --hot <file>`; `--hot` is not browser HMR (§ 6) |
| Run the **frontend dev server** | Vite | still Vite in most cases (§ 23) |
| Serve frontend + API in one process | two servers | `Bun.serve` with an `.html` route and `development` only in dev (`BUN-HTTP-10`, § 20) |
| Run Vite/Next/a frontend CLI | `npm run dev` | `bun run --bun vite` — the package is a devDependency, so `bunx` without a pin would violate `BUN-PKG-11` |
| Test a React component | Jest + jsdom + babel | `bun test` + happy-dom preload — [Bun Test](bun-test.md) |
| Install dependencies | `npm`/`pnpm` | `bun install`, `bun ci` in CI (§ 14) |
| Type check | `tsc --noEmit` | `bun check` (§ 7) |
| Server state on the client | `useEffect` + `fetch` | `TanStack Query` |

- **Bun as the dev runtime of a React app.** `bun init --react` gives a React app plus an API server; the HTML import as a `Bun.serve` route runs the bundler over the HTML's `<script>` and `<link>` (§ 20).
- **Bun beside Vite.** In an existing Vite project Bun is the package manager and the CLI's runtime (`bun run --bun vite`); invoked as `node`, it leaves `.env` loading to Vite (§ 9).
- **`bun test` for frontend code.** No DOM by default; the happy-dom preload, the `jest-dom` matchers and the `import.meta.env` keys under test are in [Bun Test](bun-test.md).
- **The boundary with `Node.js`.** A file that uses the `Bun` global stops running on Node, and `node:*` compatibility has named gaps (§ 26). A library for both runtimes uses `node:*` and treats `Bun.*` as an optional optimization; an application you control may couple and record the decision.

### HTTP framework on top of Bun

- `Bun.serve` covers routing with params, WebSocket, cookies, TLS and streaming; it does not cover composable middleware, typed input validation, an end-to-end typed client, CORS, or mapping domain errors to statuses.
- `Hono` and `Elysia` fill those gaps and carry the handler's type to the React component without a duplicated schema. The choice has its own note: `Backend no runtime Bun`.
- Warning for both: neither `hc` (Hono) nor Eden Treaty (Elysia) throws on an error response, so a naive `queryFn` leaves the TanStack Query query in `success` with the error inside `data`.

---

## 32. Verification notes

Verified on 2026-12-19 against the bun.com pages listed in the frontmatter, Bun 1.5.0. Points where the docs contradict habit, or where they changed since the previous version of this doc:

- **Type checking exists now: `bun check`.** It reports `tsc` (TypeScript 7.1) errors, exits `1` on an error, and has `--check` on `bun`, `bun test` and `bun build`. The runtime still does not type check by default. `BUN-CORE-02` keeps its text (`tsc --noEmit`); Inference: `bun check` satisfies its intent, because the docs present it as the replacement for `tsc --noEmit`.
- **`--import` and `--require` are documented aliases of `--preload`.** The previous version said `--import` was not confirmed.
- **`.env` precedence has a fourth level and a test exception:** `.env` < `.env.{NODE_ENV}` < `.env.local` < `.env.{NODE_ENV}.local`, and `.env.local` is not loaded when `NODE_ENV=test`.
- **Under `bun test`, `import.meta.env` has `MODE`, `DEV`, `PROD`, `SSR` and `BASE_URL`.** The previous version said they were `undefined` under Bun; that holds only outside `bun test` (Inference, § 9).
- **`"jsx": "preserve"` is ignored, not unsupported:** Bun still compiles the JSX. The previous version said such a project does not run.
- **The global `.bunfig.toml` is read by package-manager commands only**, and local keys override the same global keys. The previous version described a shallow merge for every command with `bun run` as the only exception.
- **`node:crypto`: `argon2()` and `argon2Sync()` are implemented** now, and `ml-kem-512` is in the missing list. `BUN-SYS-08` keeps its text, which still names `argon2`; the rest of the rule holds.
- **`node:https` gained `SNICallback`, `addContext()` and `setSecureContext()`; `https.Server` extends `tls.Server`.** The previous matrix row and mental-model statement 4 named these as gaps.
- **`node:tls`:** `pskCallback` works up to TLS 1.2; the remaining gaps are OCSP stapling and the `newSession`/`resumeSession` events.
- **`node:util` and `node:vm` are 🟢 now**; `node:http` no longer lists `keepAlive` as a no-op.
- **🔴 web globals:** `Storage`/`localStorage`/`sessionStorage` and `QuotaExceededError`. Among `node:*` modules, `node:sea` is still the only 🔴.
- **`bun:ffi` performance:** the "2–6x faster than Node-API" figure is no longer on the page; the page describes the in-engine implementation only.
- **`sourcemap: "linked"` needs `outdir` or `outfile`** (previously: `outdir`).
- **`--react-fast-refresh` requires `--development`.** The React Server Components flag listed before is not in the current CLI reference; `--app` (Bun Bake) and `--react-compiler` are marked experimental.
- **The bundler type checks with `--check`** and still does not generate `.d.ts`.
- **The single-executable page moved** from `/docs/bundler/executables` (404) to `/docs/compiler/executables`. The production recommendation there is `--compile --minify --sourcemap`, with `--bytecode` under "Bytecode compilation".
- **A compiled binary reads `.env` and `bunfig.toml` at runtime by default**; `--no-compile-autoload-dotenv` turns `.env` off.
- **Macros:** the page no longer says they run before plugins; it describes a separate macro thread that shares nothing with the importing code.
- **Unchanged and still surprising:** `bun install` does not freeze the lockfile in CI; `--frozen-lockfile` passes without a lockfile; `trustedDependencies` replaces the built-in list; the default linker depends on `configVersion` and workspaces; `overrides` and `patchedDependencies` are root-only. The test-runner notes moved to [Bun Test](bun-test.md).
- **Not re-verified here:** the HTTP and data rows of § 4 and § 28.6 (their notes live outside this repository), the `using` support details beyond TypeScript's requirements, and the exit code of `bun pm untrusted` (still undocumented).

## Related

- [Bun Test](bun-test.md) — the test runner and the `BUN-TEST-*` family
- `Bun - HTTP e Servidor` · `Bun - Dados e Persistência` · `Backend no runtime Bun`
- `Node.js` · `TypeScript` · `React.js` · `TanStack Query` · `TanStack Router` · `Tailwind CSS` · `Next.js`

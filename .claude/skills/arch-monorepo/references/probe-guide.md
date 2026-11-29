# Probe guide — `arch_probes.py`

What each probe checks, in the order a report reads them, what it misses and when a hit is not a finding. The rules live in [Feature Architecture](../../../docs/architecture/feature-architecture.md) § 11; this file only explains the probe.

```bash
python3 -I "${CLAUDE_SKILL_DIR}/scripts/arch_probes.py" --root <monorepo root>                 # monorepo scale
python3 -I "${CLAUDE_SKILL_DIR}/scripts/arch_probes.py" --root <monorepo root> --app apps/admin  # one app
```

Exit 1 when a `critical` or `high` finding exists, 0 otherwise, 2 on a usage error (no `package.json`, no workspaces, `--app` that is not an app). Output: a workspace table, the key matrix, the lateral edges, then one finding per line: `severity  rule  file:line  message`.

## How it reads the repository

- **Workspaces** come from the root `package.json` `workspaces` globs. A folder without a `package.json` is not a unit.
- **Type comes from a `tc96` manifest, else from the path.** A workspace whose `package.json` declares `"tc96": { "kind": ... }` gets its type from it: `domain` is a capability (`shared` the kernel), `infra` infra, `contract` an isomorphic contract, `sdk` and `client` a family library, `ui` generic, `kit` a test kit, `runner` tooling (an entry point, like an app), `app` an app. Its `platform` per `exports` entry says which entries run in the browser. Without a manifest, `packages/core/shared` is the kernel, `packages/core/*` a capability, `packages/infra/*` infra, `apps/*` an app, anything else generic. The workspace table marks a declared type with `*`. A repository with another layout and no manifest (`packages/domain/*`, `services/*`) gets wrong types: say so in the report and read the workspace table before trusting a finding.
- **Clients.** An app is a **client** when it depends on a UI framework, Vite or Astro, a **server** when it depends on an HTTP framework. A client is **full-stack** when its framework also runs code on the server (`@tanstack/react-start`, `next`, `@remix-run/react`, `@react-router/dev`, `nuxt`, `@sveltejs/kit`, an Astro server adapter); the table shows it.
- **Imports** are read with a regex over `.ts`, `.tsx`, `.mts`, `.cts` (not `.d.ts`), skipping `node_modules`, `dist`, `build`, `drizzle`, after every comment is blanked, so an import or an env read quoted in a JSDoc is not read. `import type` and `{ type A, type B }` count as type-only; `import X, { type Y }` does not.
- **What ships.** Tests (`*.test.*`, `*.spec.*`, `*.e2e.*`, anything under `test/`, `tests/`, `__tests__/`) and tool config files (`*.config.ts`) never reach a bundle or a deployment, so the rules about what ships (`ARCH-09`, `ARCH-11`, `ARCH-12`, `MONO-02`, `MONO-03`) skip them. Domain purity (`ARCH-04`) and doors (`ARCH-08`, `MONO-06`) still read them: a test that imports past a door, or a domain test that imports the database, is still a finding.
- **Isomorphic entry.** An entry is isomorphic when its declared `tc96` platform is `isomorphic` or `browser`, or when every value it reaches comes from a schema library (`zod`, `valibot`, TypeBox, ArkType) and it touches no `Bun.`, `window.` or `document.` (a name the file binds itself, such as `const document = …` or a parameter, is not that global). The probe follows the entry's relative imports and, through each workspace of the monorepo it imports, that workspace's exported entry (a subpath pattern such as `"./*": "./src/*.ts"` included), under the same rule: a contract that imports a pure shared kernel (`@acme/shared`, `@acme/helpers/rich-text`) is isomorphic, one that imports the database package is not. A `tc96` `contract` workspace is isomorphic by kind.

## The probes, in report order

| # | Probe | Rule | Catches | Misses |
| --- | --- | --- | --- | --- |
| P0 | enforcement | `MONO-11` | no boundary gate at all: no root `biome.json` with `noRestrictedImports` (and `noImportCycles`), no dependency-cruiser config, no ESLint boundaries config, no workspace of boundary tests. Another gate than Biome is reported as `info` | whether the overrides, or the tests, cover the right paths and run in CI: read them |
| P1 | domain purity | `ARCH-04`, `ARCH-10`, `ARCH-APP-05` | a capability or the kernel importing infra, an app, an ORM, a driver, an SDK or a framework; `drizzle-zod` in the domain; an HTTP status in the domain | a technical package missing from the list: every unknown external is printed as `info` to read |
| P2 | browser boundary | `ARCH-12`, `ARCH-APP-07` | a client importing infra or a driver; a client importing a value (not `import type`) from a capability's main entry, from a contract entry that is not isomorphic, from the server app, or from a kernel or family library entry that is not isomorphic; a client importing another client. Infra whose entry is isomorphic (an env schema helper) is `info`. In a full-stack client, files under `src/server/`, `*.server.ts`, files that declare a server function (`createServerFn`, `createServerOnlyFn`, `'use server'`) and files that import one of those directly are server-side and skipped | a value that arrives through a generic package that re-exports server code; an import used outside a server function's handler, in a file that declares one; a server route written in the route file itself |
| P3 | store crossings | `ARCH-06`, `ARCH-07` | a store folder `infra/*/src/<c>/` importing another capability's table (`schemas/<other>`) or another capability's store folder | whether the table is read or written: read the query |
| P4 | doors | `ARCH-08`, `MONO-06`, `MONO-03`, `MONO-02`, `ARCH-09` | a subpath not listed in the target's `exports`; a relative path into another workspace; an import of a workspace that is not declared; a runtime import between apps; a generic package importing domain, infra or an app; a package (not tooling) importing an app | an `exports` with conditions nested more than one level; the family rules of a `tc96` manifest (`sdk` and `client` never importing each other, families composing only in the app), which the repository's own boundary tests prove |
| P5 | env reads | `ARCH-11` | `process.env`, `Bun.env`, `import.meta.env` outside apps, tooling, tests and config files | env read through a helper (`getEnv('X')`) |
| P6 | keys | `ARCH-01`, `ARCH-APP-02` | an app folder whose key differs from a capability by a plural or a hyphen; an app folder with no capability (`info`); an app without `features/` (a server written before the convention may have `modules/`) | a capability whose folder in an app has a wholly different name |
| P7 | lateral fan-in | `MONO-12` | a capability imported by three or more other capabilities (`--fan-in` changes the threshold) | edges between client feature folders: that count is `react-structure`'s |
| P8 | server features | `ARCH-APP-03`, `ARCH-APP-04` | a file under a server's `features/` (or `modules/`, in a server written before the convention) importing infra or a driver; a feature calling `create…UseCases(` | storage reached through a helper the module imports |
| P9 | API clients | `ARCH-APP-06` | more than one `treaty(` or `edenTreaty(` call in a client, tests excluded | a raw `fetch` beside the typed client: search for it |

## When a hit is not a finding

| Hit | Not a finding when | Then |
| --- | --- | --- |
| `ARCH-01` `info` on `features/core` or `features/health` | it is an app-only concern (the API client, the shell, a health check) | leave it; name it in the report as app-only |
| `ARCH-01` `info` on any other key | — | ask: a capability not yet extracted to core, or a folder per feature (`ARCH-02`)? Read the files |
| `ARCH-07` | the read join is a recorded tradeoff, with a comment that names the record | cite the record; otherwise it is a finding |
| `ARCH-11` `info` in the `env` package | the package only builds a schema and receives the source as a parameter | leave it; `high` in any other package is a finding |
| `ARCH-12` `info` on infra imported by a client | the entry only builds a schema (an env helper that takes its source as a parameter) | leave it, and suggest classifying the package as a contract or a generic package |
| `MONO-11` `info` | the gate it names runs in CI (`bun run check`, the CI workflow) | name the gate in the report; without it in CI, it is a `high` |
| `ARCH-04` `info` on an unknown external | it is a pure library (a date library, a schema library) | leave it; a client of anything remote is a finding |
| `MONO-12` | the specification names the three consumers ("born shared") | the piece belongs in the kernel from the start (`ARCH-13`) |

## What only reading decides

`ARCH-02` and `ARCH-03` (is it a capability or a feature, a screen or a business noun), `ARCH-06` against `ARCH-07` (read or write), `ARCH-10` (has the contract drifted from the table: only the drift test knows) and `ARCH-APP-01` (a business rule written inside an app). A report says which of these it read and which it did not.

## Verified

Run against fixture monorepos shaped like Feature Architecture § 7: a clean one built from § 9, where it reports nothing and exits 0, and a dirty one with one planted case per rule, where it reports each one and exits 1. A second dirty one adds what must and must not fire: a value from a capability's main entry (fires), the contract's isomorphic entry (does not), a client test importing infra (does not), a full-stack client's server file, server function and server handler importing infra (do not) beside a screen that does (fires), a `tc96` runner reading the env (does not), a `tc96` `ui` workspace importing infra (fires), an import quoted in a JSDoc and a `drizzle.config.ts` reading the env (do not). On tc96-mono, a repository with `tc96` manifests and boundary tests instead of Biome, it exits 0 with `info` only. Re-run the fixtures before trusting it on a repository with another layout.

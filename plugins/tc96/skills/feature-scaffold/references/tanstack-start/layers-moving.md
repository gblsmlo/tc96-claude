---
description: "Moving a feature from server/ and api/ to functions/ in one change: the order of the steps and what stays out of the move."
---

# Moving a feature to functions/

The layers are in [layers.md](layers.md); where TanStack Query enters is in [layers-query.md](layers-query.md).

A feature written before `functions/` (one `api/<action>.ts` per call, one `server/<action>.ts` per server function) moves in one change per feature, in this order. Measured on a reference admin (tasks, documents, agenda, inbox) on 2026-12-07; each step names what failed when it was skipped.

1. **Baseline.** Run the feature's scoped tests, the lint and the typecheck before touching it, and keep the counts: the move must end with the same files, tests and passes (plus any file it adds to the run). A suite run in one process can fail on a clean main because one file's `mock.module` leaks into the next (one repository: 202 failures, 0 with `bun test --isolate` or `--parallel=2`); compare isolated runs.
2. **Take out what the browser reads.** `api/` was reachable from the browser, so it holds types, constants and pure functions that components import. Move them before the merge, or the `.server.ts` reaches the browser: types read off an answer to `lib/<c>-wire.ts` (`TaggedAgendaEntry`, `InboxPage`, `InboxItem`, defined from the server function's return type), input types to `lib/<c>-input.ts` (`CreateAgendaEntryInput`), pure refusal readers to `lib/` (`refusalOf`, `settleContentAccess`), a client-side prefetch that sat in `api/` to `lib/<c>-page-queries.ts`.
3. **Merge.** All `api/*.ts` into `functions/<c>.server.ts`, all `server/*.ts` into `functions/<c>.functions.ts`, imports merged by module (two files importing the same module become one import). Delete `api/` and `server/`.
4. **Rewire.** Every import of `api/<x>` and `server/<x>`, in the app and its tests, points to the pair; `mock.module` paths too. The barrel exports `./functions/<c>.functions` once and never the `.server.ts`; a sibling that took an api call from the barrel imports the `.server.ts` path from its own `.server.ts` (see `functions/`).
5. **Merge the mocks.** `mock.module` replaces the whole module. A test that mocked three files with one function each now mocks one module three times and the last call wins: write one mock that spreads the real module (`...(await import(path))`) and lists every replacement. A restore in `afterAll` restores that one snapshot.
6. **Move the feature's queries** out of the registry (see [layers-query.md § A repository with a query registry](layers-query.md#a-repository-with-a-query-registry)).
7. **Build.** Import protection fails only in the build, at bundle time, after tree-shaking: the typecheck and the tests pass while a `.server.ts` still reaches the browser. Run the app's build once per feature.
8. **Close** with the baseline's runs: same counts, lint with no new finding, the format check, then the typecheck once.

Writes that reload with `router.invalidate()` (for example `use-task-editing`, `use-pending-write`) stay as they are in this move: switching them to `<c>Mutations` with `invalidateQueries` changes what reloads after a save, so it is its own change, with an e2e proof that the screen shows what the api stored. The probe's F20 lists them.

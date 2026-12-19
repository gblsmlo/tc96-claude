# Testing

Status: draft · Applies to: ...

<!-- How this project proves that its rules hold: where each level lives and how it runs, then the registries. What a level is and how a test is written live in the sources, never here. -->

## Levels

<!-- "Here": what this project proves at that level. "Source": the doc that defines it. -->

| Level | Here | Source |
|---|---|---|
| Static | ... | ... |
| Unit | ... | [tc96 Bun tests](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/bun/bun-tests.md) |
| Integration | ... | [tc96 Bun tests](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/bun/bun-tests.md) |
| Contract | ... | [tc96 Schema First § 10](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/schema-first/README.md#10-proofs) |
| Component | ... | [STORYBOOK.md](STORYBOOK.md) |
| End-to-end | ... | [tc96 Playwright](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/playwright/README.md) |
| Accessibility | ... | ... |
| Load | ... | ... |

## By unit

<!-- Monorepo: one row per unit of a capability's vertical (MONOREPO.md). Single app: one row per kind of code (FRONTEND.md). -->

| Unit | Level | Proves | Replaced |
|---|---|---|---|

## Registries

### Where tests live and how they run

<!-- One row per level. Scoped local runs: tc96 test scope. -->

| Level | Location | Naming | Scoped command | Expected time | Runs in |
|---|---|---|---|---|---|

### Journeys

<!-- The end-to-end tests that exist, and why each one is not a lower-level test. -->

| Journey | What no lower level proves | Test file |
|---|---|---|

### Doubles

| Replaces | Kind | Lives in | Kept honest by |
|---|---|---|---|

### Quarantine

| Test | Since | Owner | Fix or delete by |
|---|---|---|---|

### Accessibility evaluations

| Page or process | Level | Evaluated by | Date | Result |
|---|---|---|---|---|

## Decisions in force

| Decision | Doc |
|---|---|
| Scoped local runs, the full suite in CI | [tc96 test scope](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/testing/test-scope.md) |

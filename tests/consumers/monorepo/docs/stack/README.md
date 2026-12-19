# Stack

How each tool this project uses applies the [foundations](../foundations/README.md).
A foundation says what a rule means; a guide here says how one tool meets it.
Delete the guides of tools this project does not use, and add one when a tool
comes in.

## Tools in use

<!-- One row per tool that shapes how code is written or checked. "Guide": the file here, or — when none is needed. -->

| Tool | Version | Used for | Guide |
|---|---|---|---|
| ... | ... | ... | ... |

## Guides

| Guide | Tool | Applies | Version |
|---|---|---|---|
| [lint-enforcement.md](lint-enforcement.md) | bun lint, Biome, Sheriff | boundaries of [architecture.md § 13](../foundations/architecture.md#13-enforcement) | 1.0.0 |
| [test-scope.md](test-scope.md) | Bun, Vitest, Biome | scoped local runs, `TEST-08` | 1.0.0 |
| [bun/bun-tests.md](bun/bun-tests.md) | `bun test` | unit and integration levels; it routes to the six `bun/bun-tests-*.md` guides | 1.0.0 |
| [react/react-feature-folder.md](react/react-feature-folder.md) | React | a client capability folder, `REACT-ARCH-*` | 1.0.0 |
| [tanstack/tanstack-router-search-params.md](tanstack/tanstack-router-search-params.md) | TanStack Router | query params as state, `STORAGE.md` | 1.0.0 |

Each guide's frontmatter carries `origin` and `local-changes`, as the
foundations do ([documentation.md § 5](../foundations/documentation.md#5-changing-a-foundation)).

## Not included

No guide was copied for end-to-end tests (Playwright) or Storybook: the tc96
plugin documents them as skills, not as guides. `TESTING.md` and
`STORYBOOK.md` hold this project's decisions for them; add a guide here when
one is written.

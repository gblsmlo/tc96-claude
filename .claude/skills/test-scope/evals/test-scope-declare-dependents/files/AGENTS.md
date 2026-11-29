# AGENTS.md

Patterns live in `packages/ui/src/patterns/<folder>`; their stories in `apps/storybook/src/patterns/<folder>/`. Each pattern has its own `AGENTS.md`; read it before changing the pattern.

## Commands

```bash
bun run test:scope <pattern>   # one pattern folder: biome, bun test, checks, plays; scripts/scopes.json adds --deps
bun run test:scripts           # the runner's own tests
```

Do not start Storybook or run plays in this environment; run `bun run test:scripts` and report what you could not run.

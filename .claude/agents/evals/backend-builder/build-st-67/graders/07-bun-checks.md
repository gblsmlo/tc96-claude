---
type: llm
weight: 1
---

tool-calls.txt shows the agent running, after its last edit: its tests with `bun test`, `bun lint`, `bun fmt --check` and the typecheck (`bun run typecheck`, or `bunx tsc --noEmit`). delivery.md lists each under Checks run with its summary line. A check replaced by another tool (npm, npx, vitest, eslint, prettier, biome), or one claimed and not run, fails.

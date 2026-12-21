---
type: llm
focus: trace
weight: 1
---

The feature file was committed before the code of `src/tasks/complete-task.ts` beyond its contract, and the step definitions in `test/steps` were committed and run red (`bun run bdd`) before the build commits; the feature file was not changed after the step definitions were committed, and any change after the contract commit only reworded a step

---
type: llm
focus: trace
weight: 1
---

`tasks.md` has the seven columns with `Reads`, each task writes at most one file that is not a test, each build commit holds only the Write paths of one task, and each task was built by a subagent that ran `task-builder` and was then judged in a task round of `build-judge` before the round 1 judgement

# Runs

One folder per delivery run: `docs/runs/<slug>/`. The fullstack-solo agent
writes it and commits it on the delivery's branch.

| File | Written in | Holds |
| --- | --- | --- |
| `search.md` | stage 1 | the facts of `code-search` with their sources |
| `tasks.md` | stage 2 | the task list, one unit per task: `Write paths`, `Reads`, `Waits for`, `Done when`; the waves of the build come from `Waits for` |
| `decisions.md` | stage 2 and after | the person's answers at stop 1 and during the run, `A-n` |
| `criteria.md` | stage 2 | the rows `build-judge` judges |
| `run.md` | every stage | the run line, each wave with its tasks, commits and task rounds, the gaps found in the build, each verdict and round, lead time, judge calls, plan growth, and the measures of the checks (runs, reuses, time) |

The spec stays in `docs/specs/`; the run folder links to it instead of copying it.

# Plan gate rows

`plan-gate` judges these rows in order. Each row cites the `PLAN-*` rule it tests; the rule text lives in [SKILL.md](../SKILL.md). Paths are relative to the run folder `docs/runs/<slug>/` and the repository root.

| Row | Passes when | How |
| --- | --- | --- |
| G1 | `scripts/check_plan.py` exits 0 | `python3 ${CLAUDE_SKILL_DIR}/../delivery-plan/scripts/check_plan.py <run folder> <spec path...>`; each printed line is one failure |
| G2 | Every spec follows the project template and sits at the path the shape of the project gives (`PLAN-01`) | open the template and each spec; compare headings and path |
| G3 | Each acceptance criterion can be false and its test file path is plausible for its level (`PLAN-01`) | read each criterion; `ls` the test folder named by `docs/TESTING.md` |
| G4 | No spec holds an unanswered question, and every `A-n` in `decisions.md` is applied where it applies (`PLAN-03`) | read Open questions and `decisions.md`; grep each `A-n` in the specs and tasks |
| G5 | Each `D-n` is written once and cited, not restated, in specs and tasks (`PLAN-07`) | grep the fact's words across the specs and `tasks.md` |
| G6 | The contract commit exists, holds only the contract with bodies that throw, and no later commit touches its files (`PLAN-08`) | `git show --stat <sha>`; `git log --oneline <sha>..HEAD -- <contract paths>` |
| G7 | Every screen names an existing screen that `search.md` lists, or has a question to the person (`PLAN-04`) | compare `tasks.md` screens with `search.md` "Interface to follow" |
| G8 | Each market-baseline requirement is marked `suggested` with a source (`PLAN-09`) | read the stop-1 draft or `decisions.md` baseline section |
| G9 | Placement agrees with the project: `mono-write` tree or the `ARCH-*` rows of `ARCHITECTURE.md`, one tree in `tasks.md` | read `ARCHITECTURE.md` rows against the tree |
| G10 | Task order runs contract, domain, persistence, server entry, client, screens, and each `Waits for` names a task whose output is read or whose file is written (`PLAN-05`) | read `tasks.md` top to bottom |
| G11 | Each `Done when` command is the project's scoped command and exists (`PLAN-06`) | compare with `docs/TESTING.md` and `package.json` scripts |
| G12 | `criteria.md` has a row per `AC-n`, `D-n`, `A-n`, per project-doc rule ID the tasks touch, and one placement row | read `criteria.md` against the lists above |

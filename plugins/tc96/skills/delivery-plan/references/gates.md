# Plan gate rows

`plan-gate` judges these rows in order. Each row cites the `PLAN-*` rule it tests; the rule text lives in [SKILL.md](../SKILL.md). Paths are relative to the run folder `docs/runs/<slug>/` and the repository root.

| Row | Passes when | How |
| --- | --- | --- |
| G1 | `scripts/check_plan.py` exits 0 | `python3 ${CLAUDE_SKILL_DIR}/../delivery-plan/scripts/check_plan.py <run folder> <spec path...>`; each printed line is one failure |
| G2 | Every spec and its feature file follow the project templates and sit at the path the shape of the project gives (`PLAN-01`, `BDD-10`) | open the templates, each spec and each feature file; compare headings and paths |
| G3 | Each acceptance criterion can be false and its test file path is plausible for its level (`PLAN-01`) | read each criterion; `ls` the test folder named by `docs/TESTING.md` |
| G4 | No spec holds an unanswered question, and every `A-n` in `decisions.md` is applied where it applies (`PLAN-03`) | read Questions and `decisions.md`; grep each `A-n` in the specs and tasks |
| G5 | Each `D-n` is written once and cited, not restated, in specs and tasks (`PLAN-07`) | grep the fact's words across the specs and `tasks.md` |
| G6 | The contract commit exists, holds only the contract with bodies that throw, and no later commit touches its files (`PLAN-08`) | `git show --stat <sha>`; `git log --oneline <sha>..HEAD -- <contract paths>` |
| G7 | Every screen names an existing screen that `search.md` lists, or has a question to the person (`PLAN-04`) | compare `tasks.md` screens with `search.md` "Interface to follow" |
| G8 | Each market-baseline requirement is marked `suggested` with a source (`PLAN-09`) | read the stop-1 draft or `decisions.md` baseline section |
| G9 | Placement agrees with the project: `mono-write` tree or the `ARCH-*` rows of `ARCHITECTURE.md`, one tree in `tasks.md` | read `ARCHITECTURE.md` rows against the tree |
| G10 | Task order runs contract, domain, persistence, server entry, client, screens, and each `Waits for` names a task whose output is read or whose file is written (`PLAN-05`) | read `tasks.md` top to bottom |
| G11 | Each `Done when` command is the project's scoped command and exists, and names test files and the type check, not the local scope, a whole package suite or a browser run (`PLAN-06`) | compare with `docs/TESTING.md` and `package.json` scripts; read what each command selects |
| G12 | `criteria.md` has a row per `AC-n`, `D-n`, `A-n`, per project-doc rule ID the tasks touch, and one placement row; every family of rules the tasks touch is settled whole, each ID a row or under Not applicable with a reason that holds; with a `docs/SECURITY.md`, each security topic the delivery touches has its `security` row, or the `security` line under Not applicable holds (`PLAN-11`) | `check_plan.py` prints no `PLAN-02` line (it checks each cited family is complete); read which families the Write paths and the layers touch, and that no family is missing as a whole; read each Not applicable reason against the tasks; read the contract, the Write paths and `search.md` "Security registries" for a permission, a field about a person, a secret or an outside input, and fail the row for each one with no `security` row |
| G13 | Each feature file parses, and its examples follow `BDD-04` to `BDD-07` and `BDD-09`; no step says in other words what an existing pattern says (`PLAN-10`) | `bun run bdd --dry-run --tags "@spec-<stem>"` exits 0 and lists every example (undefined steps are expected before `proof-author`); read each example against the rules; compare its steps with `bun run bdd --dry-run --format usage`. A failing example is fixed by rewording it in the plan, with no question to the person, when it still checks the same thing (`PLAN-10`) |

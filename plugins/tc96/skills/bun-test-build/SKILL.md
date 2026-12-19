---
name: bun-test-build
description: "Writes a bun test or configures the suite by the BUN-TEST-* rules: new test, mock, clock, React component, bunfig.toml, CI command. Not for reviewing a suite (bun-test-review) or choosing what to test (test-design)."
tags:
  - skill
  - bun
  - testing
docs:
  - /oven-sh/bun
  - ../../docs/bun/bun-test.md
rules:
  - BUN-PKG
  - BUN-TEST
---

# bun-test-build

Write a test that will exist, or configure a project's suite, under `bun test`: pick the task's cut, apply the `BUN-TEST-01` to `BUN-TEST-33` rules it needs, run the self-check and report what was run and what was not. The skill says what to load, in what order to decide and what to run; the rule text lives in the Bun tests notes and the API surface in Context7 (`/oven-sh/bun`). Never invent an ID outside that range.

## References

Read the notes of the Bun tests family by the order of step 1. Load only the sections the task needs: a unit test needs [Bun Test](../../docs/bun/bun-test.md) §§ 1, 13.2 and § 4 only.

| File | Holds | Read at |
| --- | --- | --- |
| [Bun Test](../../docs/bun/bun-test.md) | § 1 the default is one global shared by every file, and the import boundaries (`bun:test`, and what Bun does not read: `vite.config.ts`, `jest.config.js`); § 13.2 the nine silent-violation rules; § 12 the decision trees; § 15 the contract this skill implements | step 1 (§§ 1, 13.2), step 2 (§ 12) |
| the sections chosen in by-task.md | the surface the task touches | step 2 |
| [by-task.md](references/by-task.md) | the task → section map and the six cuts (write, replace, time, component, suite, CI) | step 2 |
| [runner-traps.md](references/runner-traps.md) | what you do not assume from memory, coming from Jest or Vitest | step 3 |
| [self-check.md](references/self-check.md) | the checklist, the three commands that require execution, what to deliver | steps 4 and 5 |
| [id-map.md](references/id-map.md) | the 33 `BUN-TEST-*`: doc and section | any step, to cite |
| [example-session-expiry.md](references/example-session-expiry.md) | worked case, with what was run and what was not verified | before the first task |
| `scripts/self-check.sh` | runs the checklist over the file you just wrote | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `mock.restore` undo `mock.module`?") | Find the rule in id-map.md and answer from it with its ID. Write nothing. |
| Reviewing an existing suite, diagnosing flakiness, classifying severity | `bun-test-review`. |
| Deciding what to test and at which level | `test-design`, which comes before this skill. |
| The shape of the suite across levels | `test-review`. |
| An E2E test | `playwright-build`. |
| A story or interaction test in a real browser | `storybook-test`. |
| The component, not its test | `react-developer`, `react-review`. |
| The persistence the test exercises | `drizzle-schema` for tables and the client; otherwise no skill (`docs/drizzle/README.md`). |
| The cache and invalidation the test observes | `tanstack-query`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

When the boundary is crossed, declare the handoff instead of opining outside this skill.

## Steps

1. **Load the base.** Read [Bun Test](../../docs/bun/bun-test.md) § 1, then § 13.2.
2. **Pick the cut.** Read by-task.md: write a new test, replace a dependency, control date and time, test a React component, configure the suite, assemble the CI command. Each cut names the sections to load; read [Bun Test](../../docs/bun/bun-test.md) § 12 when in doubt between two APIs.
3. **Check the runner traps.** Read runner-traps.md before writing: each one gives a test that is green and unverified.
4. **Self-check.** Run the script on the file you wrote, then the three commands of self-check.md that require execution (isolation, `--randomize`, `tsc --noEmit`). If `--randomize` broke after your test, you introduced order dependence (`BUN-TEST-09`); no flag replaces moving the setup into the file. The full diagnosis is `bun-test-review`.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" test/session.test.ts
   ```

5. **Report.** Deliver the three parts of self-check.md § What to deliver: the code, in the pattern the suite already uses (extend an existing pattern rather than introduce one); what was run, with the result; what was not verified, named. "Should pass" is not a result.

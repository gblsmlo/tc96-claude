---
name: playwright-review
description: "Audits an existing Playwright suite: eight probes before reading, eleven-level scan, agent-test checklist, findings with PW-* IDs. Read-only. Not for new tests (playwright-build) or failures (playwright-diagnose)."
tags:
  - skill
  - playwright
  - testing
  - code-review
docs:
  - /microsoft/playwright
  - ../../referencias/playwright.md
---

# playwright-review

Give a verdict on an E2E suite that already exists (the whole repository, a directory or a PR's tests): run the probes before reading the code, scan the levels in the order that fails most, classify the findings and report them with `PW-*` IDs. Read-only. The skill says what to run, in what order to scan, how to classify and how to report; the rule text lives in the notes, with the body of each family in the satellite that owns the ID. Signatures and per-version behavior come from Context7 (`/microsoft/playwright`).

## References

Never load all twelve satellites.

| File | Holds | Read at |
| --- | --- | --- |
| [Playwright](../../referencias/playwright.md) § 0 | the Node floor and the timeout table | step 1 |
| [Playwright](../../referencias/playwright.md) § 6 and § 6.1 | the 85 rules and the satellites' critical ones; § 6.2 the canonical IDs; § 7 the contract this skill implements | step 1 |
| [mapa-de-ids.md](references/mapa-de-ids.md) | the 85 `PW-*` by satellite and section; two IDs are aliases | before citing |
| the satellite for the finding | found through § 4 of [Playwright](../../referencias/playwright.md) | when a finding needs the full rule |
| [sondas.md](references/sondas.md) | the eight probes, the three mandatory stops, and what they do not catch | step 2 |
| [ordem-da-varredura.md](references/ordem-da-varredura.md) | the 11 levels, and the extra checklist for agent-generated tests | step 3 |
| [severidade-e-relatorio.md](references/severidade-e-relatorio.md) | classification, format with probe evidence, the cut, the closing | step 4 |
| [antipadroes.md](references/antipadroes.md) | ~70 antipatterns with ID and satellite | any step, to name a finding |
| [exemplo-auditoria.md](references/exemplo-auditoria.md) | a whole audit, from the probe to the "not verified" | before the first audit |
| `scripts/sondas.sh` | runs the eight probes | step 2 |
| `scripts/gerar-mapa-de-ids.sh` | regenerates the map across the three Playwright skills | after a change to the notes |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `.only` without `forbidOnly` a finding?") | Answer from the rule by ID in mapa-de-ids.md. Write nothing. |
| Writing or rewriting a test, or the fix is writing a test | `playwright-build`. |
| One concrete failure, or flakiness with a trace available | `playwright-diagnose`. |
| The shape of the suite across levels (E2E × unit × component) | `test-review`; it audits the shape, this skill the tests. |
| An unstable suite as a system, flakiness rate | `test-diagnose`. |
| A test under `bun test` | `bun-test-review`. |

## Steps

1. **Load the base.** Read [Playwright](../../referencias/playwright.md) § 0, then § 6 and § 6.1, then mapa-de-ids.md.
2. **Probe before reading.** Run:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/sondas.sh" e2e
   ```

   Three mandatory stops:

   | Probe | If it shows | Do |
   | --- | --- | --- |
   | S2 | `.only` without `forbidOnly` | Report it: CI may be green running 1 of N. |
   | S8 | `storageState` outside `.gitignore` | A security finding: report it separately and first. |
   | S3 | `trace: 'off'` | Stop the flakiness audit: the first finding is the configuration. |

   S6 without `no-floating-promises` is blocking without interrupting: an assertion without `await` always passes and nobody sees it.
3. **Scan in the order that fails most.** Follow ordem-da-varredura.md: an assertion that asserts nothing, an invented wait, a fragile locator, an action that switches off verification, isolation and session, wrong level, structure, network and data, snapshots, configuration and CI, style. If the suite has agent tests, also apply the extra checklist; its central item is an assertion deleted by a healer, the easiest way to make a test pass (`PW-AGT-05`).
4. **Classify and report.** Follow severidade-e-relatorio.md. Blocking is what makes CI lie, High is what produces flakiness today, Medium is debt. For a probe the evidence is the command's output, pasted, with the exit code when the exit code is the finding. Three things are not findings: the absence of a test, `getByTestId` with the debt recorded, and the choice of suite proportion (`TS-CORE-02`, in `test-review`). Then:
   1. Turn a probe into a gate: `forbidOnly`, `trace`, lint, `.gitignore`.
   2. Separate "not protected" from "broken", and "wrong level" from "bad test": the second is fixed by moving, not by improving.
   3. An exposed credential goes separately and first.
   4. Declare what was not verified.

## Report

The report ends with these parts, in this order.

1. **Findings,** one table ordered by severity (Blocking, High, Medium), never by file:

   | Severity | file:line | Finding | ID | Smallest fix |
   | --- | --- | --- | --- | --- |

   Every row has a `file:line` and an ID written in full (`PW-EXP-01`).
2. **Probes,** the output of `sondas.sh` pasted, with the exit code where the exit code is the finding.
3. **Not verified:** each probe or level of the scan that did not run, and why.

## Related skills

`bun-test-review` is the equivalent audit under Bun; `react-review` and `drizzle-review` are where the finding format comes from.

---
name: bun-test-review
description: "Reviews an existing bun test suite or finds why a test is flaky: eight probes, then findings classified with BUN-TEST-* IDs. Read-only. Not for writing tests (bun-test-build) or the shape across levels (test-review)."
tags:
  - skill
  - bun
  - testing
  - code-review
docs:
  - /oven-sh/bun
  - ../../docs/bun/bun-test.md
rules:
  - BUN-TEST
---

# bun-test-review

Give a verdict on a suite that already exists under `bun test`, or the cause of a test that fails intermittently: run the probes for what reading misses, scan in the order that fails most, classify the findings with `BUN-TEST-*` IDs and report. Read-only. The skill says what to run, in what order to scan, how to classify and how to report; the rule text lives in the Bun tests notes and the API surface in Context7 (`/oven-sh/bun`). Never invent an ID: the family runs from `BUN-TEST-01` to `BUN-TEST-33`.

## References

Load only the sections the finding needs, after you have the cause: § 4 writing, § 5 snapshots, § 6 mocks, § 7 time, § 8 lifecycle, § 9 isolation, § 10 DOM, § 11 coverage and CI.

| File | Holds | Read at |
| --- | --- | --- |
| [Bun Test](../../docs/bun/bun-test.md) | § 1 one `globalThis` shared by every file is the default; § 13 and § 13.2 the rules and the nine silent-violation ones; § 12.1 the flakiness tree; § 15 the contract this skill implements | step 1 |
| [id-map.md](references/id-map.md) | the 33 `BUN-TEST-*`: doc and section | before citing |
| [probes.md](references/probes.md) | the eight probes, the stops, and what they do not catch | step 2 |
| [scan-order.md](references/scan-order.md) | the nine scan steps, and the symptom → cause table for flakiness | steps 3 and 4 |
| [severity-and-report.md](references/severity-and-report.md) | classification, finding format, the finding × opinion cut | step 5 |
| [antipatterns.md](references/antipatterns.md) | the antipattern grid with ID and section | any step, to name a finding |
| [example-review.md](references/example-review.md) | a whole review, from the probes to the "not verified" | before the first review |
| `scripts/probes.sh` | runs the mechanical probes; with `--run`, also those that need the suite up | step 2 |
| `scripts/generate-id-map.sh` | regenerates the map in both bun-test skills | after a change to the Bun tests notes |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `.only` harmless in CI?") | Find the rule in id-map.md and answer from it with its ID. Write nothing. |
| Writing a new test, configuring the suite, or the fix is a new test | `bun-test-build`. |
| The shape of the suite across levels (E2E × unit × component) | `test-review`. |
| The suite as a system: flakiness rate, credibility | `test-diagnose`. |
| An E2E test that fails | `playwright-diagnose`. |
| The component, not its test | `react-review`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Load the base.** Read [Bun Test](../../docs/bun/bun-test.md) §§ 1, 13, 13.2, then id-map.md, then § 12.1.
2. **Probe before reading.** Run from the project root:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" --run
   ```

   Two mandatory stops:

   | Probe | If it shows | Do |
   | --- | --- | --- |
   | S1 | a file outside the discovery pattern | Stop on that file: a file that never ran has no assertion defect that matters. |
   | S5 | a coverage gate that does not fail | Stop on it: any discussion of coverage becomes decorative. |

   One reading names the cause by itself: S2 fails and S3 passes means state leaking through the shared `globalThis`; with that on, criticizing assertions one by one is noise. Read every probe against S0, the plain `bun test`: when the baseline is red, S4 and S5 fail with it and are not two more findings. Never conclude "no order dependence" from one `--randomize` run; the script tries eight seeds.
3. **Scan in the order that fails most.** Follow scan-order.md: assertion that may not have run, mock and spy leakage, isolation and order, waiting and time, marks that erase signal, snapshot, DOM and component, CI gates, configuration. If a step produces a finding that invalidates the next (the preload does not restore mocks; the suite fails with `--randomize`), stop reviewing the interior.
4. **Diagnose flakiness by symptom.** Use the table of scan-order.md. Two readings decide on their own:
   - passes alone, fails together, and `--isolate` fixes it: state in the shared global (`BUN-TEST-02`, `-03`, `-09`);
   - fails only with `--parallel`: an external resource shared across workers (`BUN-TEST-10`), or a preload that starts something (`BUN-TEST-24`).

   `test.serial` sequences within a file and never resolves a dependency between files (`BUN-TEST-09`).
5. **Classify and report.** Follow severity-and-report.md. The line between Blocking and High: does the defect make CI lie? A test that does not run and a gate that does not close give a false green, a different category from "fragile test". Use the four-part format, `file:line` always, and paste the probe's evidence when the finding is about shape. Then:
   1. Turn a probe into a gate: `--randomize` in CI, `tsc --noEmit` as its own step, threshold on `lines`.
   2. Order by severity, not by directory.
   3. Declare what was not verified; a probe run over an already-broken suite is not conclusive.

## Related skills

`playwright-review` is the equivalent audit in E2E; `react-review` is where the finding format comes from.

---
name: playwright-diagnose
description: "Finds the cause of one failing or flaky Playwright test: reads the trace first, bisects with isolar.sh, cites PW-* IDs. Not for new tests (playwright-build), suite audits (playwright-review) or suite flakiness (test-diagnose)."
tags:
  - skill
  - playwright
  - testing
  - flaky-tests
docs:
  - /microsoft/playwright
  - ../../referencias/playwright.md
  - ../../referencias/playwright-debug-e-trace.md
# After each edit of a Playwright test, run the self-check on that file and hand back every ✗ with its PW-* ID.
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/playwright-check.sh" ] && exec "$d/playwright-check.sh"; done; exit 0'''
---

# playwright-diagnose

Diagnose one test that fails, or fails only sometimes (flaky, only in CI, only in parallel, a screenshot that differs for no reason, a timeout with no clear cause): read the trace before touching the code, bisect with the executable script that prints the hypothesis each run eliminates, name the cause with `PW-*` IDs and report with evidence from the trace. The skill says what to obtain, in what order to read and how to eliminate hypotheses; the rule text lives in the notes. Signatures and per-version behavior come from Context7 (`/microsoft/playwright`).

## References

Load the satellite for the cause only after you have the cause.

| File | Holds | Read at |
| --- | --- | --- |
| [Playwright](../../referencias/playwright.md) § 0 | the timeout table: which one blew | step 1 |
| [Playwright](../../referencias/playwright.md) § 5.2 | the diagnostic tree; § 6 the `PW-*` rules; § 7 the contract this skill implements | step 4 |
| [Playwright - Debug e Trace](../../referencias/playwright-debug-e-trace.md) § 3 | reading the trace in four steps | step 3 |
| [mapa-de-ids.md](references/mapa-de-ids.md) | the 85 `PW-*` by satellite and section; two IDs are aliases | before citing |
| [leitura-do-trace.md](references/leitura-do-trace.md) | how to obtain the trace and the four tabs, with the Log message table | steps 2 and 3 |
| [arvore-de-hipoteses.md](references/arvore-de-hipoteses.md) | the eight items of the tree and the bisection | steps 4 and 5 |
| [falha-so-em-ci.md](references/falha-so-em-ci.md) | the four CI causes, and the two traps that look like flakiness | step 6 |
| [conserto-x-anestesico.md](references/conserto-x-anestesico.md) | the seven anesthetics, the finding format and the closing | steps 7 and 8 |
| [exemplo-diagnostico.md](references/exemplo-diagnostico.md) | a whole diagnosis, from the trace to the finding | before the first task |
| `scripts/isolar.sh` | runs the bisection battery and prints the hypothesis each run eliminates | step 5 |

## When this skill stops or hands over

This skill diagnoses one test, by reading a trace. The suite as a system (flakiness rate, trust, ability to detect a break) is read from the CI history by `test-diagnose`; arriving there with one red test, or here with "the suite is flaky", is the wrong tool.

| Case | Do |
| --- | --- |
| A question only ("why does `--debug` always pass?") | Answer from the rule by ID (`PW-DBG-02`). Write nothing. |
| Writing or rewriting a test | `playwright-build`. |
| Auditing a suite with no concrete failure | `playwright-review`. |
| The suite has lost credibility; measuring flakiness | `test-diagnose`. |
| A failing test under `bun test` | `bun-test-review`. |
| The failure is a real product defect | The test worked: report the defect and stop. Confusing "red test" with "bad test" is how a suite loses its signal. |

## Steps

1. **Rule out a product defect.** Ask first: is the failure a real product defect? If so, stop as the table says.
2. **Obtain the trace.** Without a configured trace every CI failure is guesswork; if `trace` is `'off'`, the first finding is the configuration (`PW-CFG-02`), not the test. Commands per situation, and why `--debug` cannot settle flakiness (`PW-DBG-02`), are in leitura-do-trace.md.
3. **Read the trace in four steps.** Errors (which action failed), the Log for that action (at which check it stalled), Snapshot Before (what was on screen), Network. The Log message table of leitura-do-trace.md maps each message to its cause; no `console.log` gives it.
4. **Walk the tree, in order.** The eight items of arvore-de-hipoteses.md, without skipping. Raising `retries` is never the answer (`PW-RUN-03`).
5. **Isolate by bisection.**

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/isolar.sh" e2e/checkout.spec.ts:52 20
   ```

   `--repeat-each` confirms intermittency; `--workers=1` points at shared state; the case alone points at order dependence; the CI container points at environment parity. `--workers=1` diagnoses; it does not fix.
6. **A failure that only happens in CI.** Follow falha-so-em-ci.md: a slower CI, environment parity, server state, setup that did not run; plus the two traps that look like flakiness, a Service Worker intercepting before the `route` (`PW-NET-03`) and blocked images in a suite with screenshots (`PW-SNAP-06`).
7. **Fix, not anesthetic.** The seven fixes that make the red disappear without solving anything are in conserto-x-anestesico.md; the worst is removing the assertion, which a healer with no declared spec does on its own (`PW-AGT-05`).
8. **Close and report.** Use the report below, with evidence from the trace and the tab; "looks like timing" is not evidence. If the cause is a product defect, the fix is in the product, and saying so explicitly is this skill's main value.
   1. `--repeat-each=20` confirms the fix; one green run proves nothing on a 1-in-4 flake.
   2. A product defect: the test does not change.
   3. Environment parity: the fix is the pipeline.
   4. Turn the diagnosis into a gate: trace on, flaky not counting as green.
   5. If the same test goes flaky again, the root cause was not found (`TS-PROC-08`).
   6. Declare what was not verified.

## Report

End the response with this block, every line filled. A line you cannot fill says why; it is never dropped. The finding format is in conserto-x-anestesico.md.

```
Cause: <the cause, and the trace evidence that shows it — the action, its time, the network or console line>
Hypotheses eliminated: <each isolar.sh run, pasted, and what it ruled out>
Rules applied: <each ID written in full, e.g. `PW-DBG-01`>
Fix, not anesthetic: <the change, and why it is not a retry, --workers=1 or a fixed wait>
Proof: <the run that failed before and passes after, with --repeat-each>
Not verified: <what no run proved, e.g. the CI environment>
```

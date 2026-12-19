---
name: playwright-build
description: "Writes or changes a Playwright E2E test by the PW-* rules: locators, web-first assertions, what to replace, page objects, fixtures, 12-item self-check. Not for suite review (playwright-review) or failures (playwright-diagnose)."
tags:
  - skill
  - playwright
  - testing
  - e2e
docs:
  - /microsoft/playwright
  - ../../referencias/playwright.md
  - ../../referencias/playwright-locators.md
  - ../../referencias/playwright-assertions.md
  - ../../referencias/playwright-agents-cli-e-mcp.md
# After each edit of a Playwright test, run the self-check on that file and hand back every ✗ with its PW-* ID.
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/playwright-check.sh" ] && exec "$d/playwright-check.sh"; done; exit 0'''
---

# playwright-build

Write or edit a test that will exist (a new `*.spec.ts`, one more case, a page object, a fixture, an authentication setup) by the 85 `PW-*` rules, run the executable self-check and deliver with the report block. The skill says what to load, in what order to decide and what to check; the rule text lives in the notes, with the full body in the satellite that owns each ID. Signatures and per-version behavior come from Context7 (`/microsoft/playwright`). Structure verified against playwright.dev on 2026-08-20, over `@playwright/test` 1.62.1.

## References

Never load all twelve satellites: a simple flow test needs the first five rows.

| File | Holds | Read at |
| --- | --- | --- |
| [Playwright](../../referencias/playwright.md) § 0 | the Node floor and the timeout table (`actionTimeout` is `0`, not 30 s) | step 1 |
| [Playwright](../../referencias/playwright.md) § 2 | a locator is a lazy query; the waiting belongs to the tool | step 1 |
| [Playwright](../../referencias/playwright.md) § 6 and § 6.1 | the inviolable rules and the satellites' critical ones; § 7 is the contract this skill implements | step 1 |
| [Playwright - Locators](../../referencias/playwright-locators.md) | no test exists without a locator | step 2 |
| [Playwright - Assertions](../../referencias/playwright-assertions.md) | the inseparable pair of the locator | step 3 |
| the satellite for the surface touched | network, auth, fixtures, snapshots, found through § 4 of [Playwright](../../referencias/playwright.md) | steps 4 and 5 |
| [locator-e-assercao.md](references/locator-e-assercao.md) | the priority order, what to do with ambiguity, the assertion table | steps 2 and 3 |
| [ambiente-e-estrutura.md](references/ambiente-e-estrutura.md) | what to replace, page objects, fixtures, the three invariants | steps 4 and 5 |
| [autoverificacao.md](references/autoverificacao.md) | the 12 items, the three checks worth most, the closing | steps 6 and 7 |
| [antipadroes.md](references/antipadroes.md) | 30 antipatterns with ID and satellite | any step, to name a finding |
| [mapa-de-ids.md](references/mapa-de-ids.md) | the 85 `PW-*` by satellite and section, and the two aliases | any step, to find a rule |
| [exemplo-pedido-na-lista.md](references/exemplo-pedido-na-lista.md) | worked case, from the three questions to the self-check | before the first task |
| `scripts/autoverificar.sh` | runs the 12 items over the file you just wrote | step 6 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `.first` acceptable?") | Find the rule by ID in mapa-de-ids.md and answer from it. Write nothing. |
| Reviewing a suite that already exists | `playwright-review`. |
| A test that fails, or fails sometimes | `playwright-diagnose`; read the trace before editing. |
| Deciding whether this should be E2E | `test-design`; the answer is usually "no". |
| A unit or integration test under Bun | `bun-test-build`. |
| A component's visual state | `storybook-test`. |
| Wiring test agents into the repository | [Playwright - Agents, CLI e MCP](../../referencias/playwright-agents-cli-e-mcp.md). |

## Steps

1. **Ask three questions before the first line.** Load the first three rows of the table above, then answer:

   | Question | If the answer is |
   | --- | --- |
   | What can go wrong here? | I cannot say: the test should not be written yet |
   | Is this a journey, or a rule? | a rule: it is not E2E (`TS-CORE-02`); go to `bun-test-build`, because a rule goes to the cheapest layer |
   | Does this state already exist, or do I have to create it? | create: through the API, not through the UI (`PW-NET-06`) |

2. **Choose the locator in priority order.** `getByRole`, then `getByLabel`/`getByPlaceholder`/`getByAltText`/`getByText`, then `getByTestId` (record the debt), then CSS (with justification). Ambiguity is not resolved with `.first` (`PW-LOC-02`): use `filter({ hasText })`, a container, `filter({ has })`. If `getByRole` cannot reach it, the finding is usually about the component. Detail in locator-e-assercao.md.
3. **Assert on the condition, never on a read value** (`PW-EXP-01`). A web-first assertion without `await` passes always (`PW-CORE-04`); the only automatic defense is `no-floating-promises`. Never assert absence on its own (`PW-EXP-06`); `toPass` without a `timeout` is a finding (`PW-EXP-03`).
4. **Decide what to replace.** Ask: if the real dependency diverged, should this test break? Yes: do not replace it. Third-party network, browser APIs, the clock and the session get replaced; server state gets created for real through `request` (`PW-NET-06`). The mock's shape derives from the server's type (`PW-NET-04`). The table is in ambiente-e-estrutura.md.
5. **Structure the test.** A page object for a sequence of actions, a fixture for setup with a lifecycle, a setup project for login. Three invariants (`PW-STR-02`, a `Locator` return, `PW-FIX-05`) are in ambiente-e-estrutura.md.
6. **Self-check.** Run the script, then the three checks of autoverificacao.md § The three checks worth more than the twelve:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/autoverificar.sh" e2e/orders.spec.ts
   ```

7. **Close and report.** Go through autoverificacao.md § Closing, then end the response with the delivery block, every line filled.

## Report

A line you cannot fill says why; it is never dropped.

```
Changed: <each spec, page object, fixture and config file, and what it covers>
Rules applied: <each ID written in full, e.g. `PW-LOC-01`, `PW-EXP-01`, with where it applies>
Self-check, pasted: <the twelve lines of autoverificar.sh on the files you wrote; each ✗ that stays is justified here>
Red on purpose: <what you broke in the app, which test went red, and that you reverted it>
  $ playwright test <your files> --repeat-each=5 -> <the summary line>
  $ playwright test                               -> <the summary line of the whole suite>
Not verified: <what no run proved>
```

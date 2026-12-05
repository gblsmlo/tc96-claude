---
name: playwright-ci
description: "Use when a Playwright suite's CI pipeline on GitHub Actions needs to be built, grown or audited — \"set up E2E in CI\", \"the E2E job takes 40 minutes\", \"run only the specs this PR affects\", \"shard and merge the reports\", \"WebKit and Firefox only at night\", \"which check should branch protection require\", \"nobody noticed the nightly suite is red\". Splits the suite into tiers by event, plans the affected specs with a path map that falls back to everything, shards with per-engine blobs merged into html and json, writes failed and flaky tests to the job summary, keeps one aggregate required check, and tracks a red scheduled run in an issue, citing PW-CI-* and PW-RUN-* IDs, with an executable 16-item self-check. Not for writing a test (playwright-build), a failing test (playwright-diagnose), reviewing specs (playwright-review), or a local scoped run (test-scope)."
source: "[Playwright - Pipeline de CI](../../referencias/playwright-pipeline-ci.md)"
docs:
  - /microsoft/playwright
tags:
  - skill
  - playwright
  - testing
  - ci
  - github-actions
---

# playwright-ci

> **Source of this skill:** [Playwright - Pipeline de CI](../../referencias/playwright-pipeline-ci.md), after § 6 of [Playwright - Execução, Retries e CI](../../referencias/playwright-execucao-retries-e-ci.md), with the [Playwright](../../referencias/playwright.md) hub as the router. The 97 rules of the `PW-*` family live in § 6 of the hub; the 12 `PW-CI-*` have their full body in the pipeline satellite.
> This skill **does not contain** the text of the rules — it says what to load, in what order to decide and what to check before delivering.
> **API surface:** resolve it through Context7 — `/microsoft/playwright`. Flags, reporter options and environment variables come from there; the rule and the ID come from the knowledge base.

Contract this skill implements: [Playwright](../../referencias/playwright.md) § 7 ("Contrato de skill").
Drawn from the pipeline of `vercel-labs/ui`, read on **2026-12-04**; Playwright facts verified against playwright.dev on the same day.

---

## When to use

Building, growing or auditing **the pipeline around the suite**: the workflows, the setup action, the CI half of `playwright.config.*`, and the scripts the workflows call.

| Situation | Go to |
| --- | --- |
| writing or editing a spec, page object or fixture | `playwright-build` |
| a test that fails, fails only in CI, or flakes | `playwright-diagnose` — **read the trace first** |
| a verdict on the specs themselves | `playwright-review` |
| running the tests of the folder you changed, locally | `test-scope` |
| a GitHub Actions question with no Playwright in it | [Github Actions](../../referencias/github-actions.md) |

**The cut this skill applies before anything:** if the whole suite runs in one runner in under ~10 minutes, it **does not tier**. One workflow with the checklist of § 6.3 of the execution satellite is the answer, and Steps 2 and 3 are skipped.

---

## Minimum loading

| Order | Load | Why |
| --- | --- | --- |
| 1 | [Playwright](../../referencias/playwright.md) § 6 and § 6.1 | the inviolable rules, `PW-RUN-01` and `PW-CFG-02` among them |
| 2 | [Playwright - Execução, Retries e CI](../../referencias/playwright-execucao-retries-e-ci.md) § 4 to § 6 | retries, reporters, shard, the base workflow and its checklist |
| 3 | [Playwright - Pipeline de CI](../../referencias/playwright-pipeline-ci.md) | tiers, the affected selection, the report, the required check |
| 4 | the reference below for the step at hand | one at a time |

**Never load all the satellites.** Locators, assertions and fixtures are not this skill's surface.

References in this skill:

| File | What for |
| --- | --- |
| `${CLAUDE_SKILL_DIR}/references/niveis-e-selecao.md` | measuring first, the tier table, the plan job, the path map and the affected job |
| `${CLAUDE_SKILL_DIR}/references/shards-e-relatorio.md` | the CI config, the matrix, blobs per engine, merge, summary, the aggregate check, concurrency |
| `${CLAUDE_SKILL_DIR}/references/setup-e-servidor.md` | the setup action, the server, scheduled runs and their issue, the publish gate, the local slot |
| `${CLAUDE_SKILL_DIR}/references/autoverificacao.md` | the 16 checks and the four that only reading proves |
| `${CLAUDE_SKILL_DIR}/references/exemplo-vercel-labs-ui.md` | worked case: each `PW-CI-*` in a real pipeline, by file and line |
| `${CLAUDE_SKILL_DIR}/references/mapa-de-ids.md` | the 97 `PW-*` by satellite and section, and the two aliases |
| `${CLAUDE_SKILL_DIR}/scripts/autoverificar-pipeline.sh` | runs the 16 checks over the workflows and configs |
| `${CLAUDE_SKILL_DIR}/scripts/specs-afetadas.sh` | plans the affected specs for a by-feature layout: `mode=none\|some\|all` |
| `${CLAUDE_SKILL_DIR}/scripts/report-summary.mjs` | writes failed, flaky and slowest specs to the job summary, with a warning per flaky |

---

## Step 1 — Measure before deciding

Read the last run before writing YAML: total time, time per project, how many tests per browser, how many runners the full matrix would need. The tier decision comes from these numbers, not from the size of the repository (`PW-CI-01`).

---

## Step 2 — Tiers by event

PR and push run the **affected** specs on the primary browser; a label opts a PR into every browser; the nightly schedule runs the secondary browsers; the weekly one runs everything. One `ci.yml` with a `plan` job holds the logic; the schedules call it with `workflow_call`. Detail: `${CLAUDE_SKILL_DIR}/references/niveis-e-selecao.md`.

---

## Step 3 — The affected selection

**`--only-changed` is not the selection** (`PW-CI-02`): it sees changed test files, and an E2E test does not import the app. Map app paths to spec folders and fall back to **everything** on shared code, config, lockfile, workflow, a spec helper, or a path the map does not know. `mode=none` runs nothing; the runner is never called with an empty filter.

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/specs-afetadas.sh" origin/main apps/web/src/features e2e
```

---

## Step 4 — Shards and what the run page shows

`fullyParallel` (`PW-RUN-01`), `fail-fast: false`, a blob per shard named with the engine, a merge with `!cancelled()` into `html,json` (`PW-CI-04`), and `report-summary.mjs` on the JSON (`PW-CI-05`). `globalTimeout` under the job's timeout (`PW-CI-06`). A file that only skips on a project leaves it by `testIgnore` (`PW-CI-11`). Detail: `${CLAUDE_SKILL_DIR}/references/shards-e-relatorio.md`.

---

## Step 5 — One required check, and concurrency

The branch protection requires **one** fixed-name aggregate job with `if: always()` (`PW-CI-03`). A PR cancels its previous run; a push to the default branch groups by SHA and never cancels the one before (`PW-CI-09`).

---

## Step 6 — Setup, server, schedules

A setup action that installs only the job's browsers, from the package that declares `@playwright/test`, with a time limit per attempt (`PW-CI-07`). The production build behind `webServer` in CI (`PW-CI-08`). A red scheduled run keeps an issue open until the first green one, and a schedule skips a SHA it already tested (`PW-CI-10`). Local scripts that open a browser go through a machine-wide slot (`PW-CI-12`). Detail: `${CLAUDE_SKILL_DIR}/references/setup-e-servidor.md`.

---

## Step 7 — Self-check before delivering

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/autoverificar-pipeline.sh" .github/workflows
```

Sixteen checks by grep, plus the four that only reading proves: each event's tier, the fallback to everything, the aggregate as the only required check, and the per-SHA group on push. Detail: `${CLAUDE_SKILL_DIR}/references/autoverificacao.md`.

---

## Step 8 — Closing

1. **Prove the fallback:** run `specs-afetadas.sh` against a branch that touches a feature, a shared module and the config, and paste the three `mode=` lines.
2. **Run the workflow once** (`workflow_dispatch` on the branch, `gh workflow run ci.yml -f suite=full --ref <branch>`) and read the job summary it wrote.
3. **Point the branch protection** at the aggregate check, and only at it.
4. **Declare what you did not cover:** a tier you left out, a browser that runs only at night.

**Delivery block — end the response with it, every line filled.** A line you cannot fill says why; it is never dropped.

```
Changed: <each workflow, action, config and script, and what it does>
Tiers: <event → what runs, one line each>
Rules applied: <each ID written in full, e.g. `PW-CI-02`, `PW-RUN-01`, with where it applies>
Self-check, pasted: <the sixteen lines of autoverificar-pipeline.sh; each ✗ that stays is justified here>
Fallback proof: <the mode= lines of specs-afetadas.sh for a feature, a shared file and the config>
Run: <the workflow run URL and its summary line> | not run: <why>
Required check: <the name the branch protection requires> | not changed: <why>
Not verified: <what no run proved>
```

---

## Example

*"The E2E job takes 38 minutes on every PR."* Step 1 finds 1,200 tests on three browsers in one runner. Step 2 moves WebKit and Firefox to the nightly run; Step 3 maps `apps/web/src/features/<f>` to `e2e/<f>`, so a PR on one feature runs its folder on Chromium. Step 4 shards the nightly matrix with per-engine blobs; Step 5 makes `CI passed` the only required check. The PR waits for one runner instead of 38 minutes, and nothing goes more than a week without running.

Full case, from a real pipeline: `${CLAUDE_SKILL_DIR}/references/exemplo-vercel-labs-ui.md`.

---

## Related

- [Playwright - Pipeline de CI](../../referencias/playwright-pipeline-ci.md) — source of this skill
- [Playwright - Execução, Retries e CI](../../referencias/playwright-execucao-retries-e-ci.md) — shard, retry, reporters, the base workflow
- [Playwright](../../referencias/playwright.md) — the hub: § 6, § 7
- `playwright-build` · `playwright-review` · `playwright-diagnose` — the sibling skills
- `test-scope` — the local scoped run, before the pipeline

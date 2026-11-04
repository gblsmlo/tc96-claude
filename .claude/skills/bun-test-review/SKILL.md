---
name: bun-test-review
description: Use when an existing bun test suite needs a verdict or a flaky test needs its cause — "review our tests", "passes alone and fails in the suite", "this test never runs", "do the coverage and type gates really close", "how severe is this test problem". Runs seven executable probes for what reading misses, then classifies the findings with BUN-TEST-* IDs. Read-only. Not for writing a new test or configuring a suite (bun-test-build), or the shape of the suite across test levels (not covered here).
source: "[Bun - Tests](.claude/docs/bun/bun-tests.md)"
docs:
  - /oven-sh/bun
tags:
  - skill
  - bun
  - testing
  - code-review
---

# bun-test-review

> **Source of this skill:** [Bun - Tests](.claude/docs/bun/bun-tests.md) — the normative § 6 (`BUN-TEST-01` to `BUN-TEST-29`), § 6.1 with the seven silent-violation rules, and § 5.1 with the flakiness tree.
> This skill **does not contain** the text of the rules — it says what to run, in what order to scan, how to classify and how to report.
> **API surface:** resolve it through Context7 — `/oven-sh/bun`. Signature, option and per-version behavior come from there; the rule and the ID come from the family docs.

Contract this skill implements: [Bun - Tests](.claude/docs/bun/bun-tests.md) § 7 ("Skill contract").

---

## When to use

Reviewing a suite that **already exists** under `bun test`, or diagnosing a test that fails intermittently.

| Situation | Go to |
| --- | --- |
| writing a new test, configuring the suite | `bun-test-build` |
| the **shape** of the suite across levels (E2E × unit × component) | `test-review` |
| the suite as a system: flakiness rate, credibility | `test-diagnose` |
| an E2E test that fails | `playwright-diagnose` |
| reviewing the component, not its test | `react-review` |

---

## Minimum loading

| Order | Load | Why |
| --- | --- | --- |
| 1 | [Bun - Tests](.claude/docs/bun/bun-tests.md) § 2 | one `globalThis` shared by every file is the default |
| 2 | [Bun - Tests](.claude/docs/bun/bun-tests.md) § 6 and § 6.1 | the rules, and the seven silent-violation ones |
| 3 | `.claude/skills/bun-test-review/references/id-map.md` | before citing — and to find **which satellite** holds the body |
| 4 | [Bun - Tests](.claude/docs/bun/bun-tests.md) § 5.1 | the flakiness tree |
| 5 | the satellite for the finding | only after you have the cause |

**Never load all six satellites.** And **never invent an ID** — the family runs from `BUN-TEST-01` to `BUN-TEST-29`.

References in this skill:

| File | What for |
| --- | --- |
| `.claude/skills/bun-test-review/references/probes.md` | the seven probes, the stops, and what they do not catch |
| `.claude/skills/bun-test-review/references/scan-order.md` | the nine steps, and the symptom → cause table for flakiness |
| `.claude/skills/bun-test-review/references/severity-and-report.md` | classification, finding format, and the finding × opinion cut |
| `.claude/skills/bun-test-review/references/antipatterns.md` | the antipattern grid with ID and satellite |
| `.claude/skills/bun-test-review/references/id-map.md` | the 29 `BUN-TEST-*`: declaration, **satellite of the body** and section |
| `.claude/skills/bun-test-review/references/example-review.md` | a whole review, from the probes to the "not verified" |
| `.claude/skills/bun-test-review/scripts/probes.sh` | runs the mechanical ones; with `--run`, also the ones that need the suite up |
| `.claude/skills/bun-test-review/scripts/generate-id-map.sh` | regenerates the map in both skills |

---

## Step 1 — Probe before reading

```bash
bash .claude/skills/bun-test-review/scripts/probes.sh --run
```

**Two mandatory stops:**

| Probe | If it shows… | Why |
| --- | --- | --- |
| S1 | a file outside the discovery pattern | a file that never ran has no assertion defect that matters |
| S5 | a coverage gate that does not fail | any discussion of coverage becomes decorative |

And one reading that names the cause by itself: **S2 fails and S3 passes** → state leaking through the shared `globalThis`. With that switched on, criticizing assertions one by one is noise.

Read every probe against **S0, the plain `bun test`**: when the baseline is red, S4 and S5 fail with it, and they are not two more findings. And never conclude "no order dependence" from one `--randomize` run — the script tries eight seeds for that reason.

---

## Step 2 — Scan in the order that fails most

`.claude/skills/bun-test-review/references/scan-order.md`: assertion that may not have run → mock and spy leakage → isolation and order → waiting and time → marks that erase signal → snapshot → DOM and component → CI gates → configuration.

If a step produces a finding that invalidates the next one (the preload does not restore mocks; the suite does not pass with `--randomize`), **stop reviewing the interior**.

---

## Step 3 — Diagnose flakiness by symptom

The symptom → cause table is in the same reference. Two readings that decide on their own:

- **passes alone, fails together, and `--isolate` fixes it** → state in the shared global (`BUN-TEST-02`, `-03`, `-09`);
- **fails only with `--parallel`** → an external resource shared across workers (`BUN-TEST-10`), or a preload that starts something (`BUN-TEST-24`).

**`test.serial` never resolves a dependency between files** — it sequences within the file. A proposed fix using `serial` for a cross-file dependency is wrong (`BUN-TEST-09`).

---

## Step 4 — Classify and report

`.claude/skills/bun-test-review/references/severity-and-report.md`. The criterion between Blocking and High: **does the defect make CI lie?** A test that does not run and a gate that does not close produce false green — a different category from "fragile test".

Four-part format, with `file:line` always, and **the probe's evidence pasted in** when the finding is about shape.

---

## Step 5 — Closing

1. **Turn a probe into a gate** — `--randomize` in CI, `tsc --noEmit` as its own step, threshold on `lines`.
2. **Order by severity**, not by directory.
3. **Declare what was not verified** — a probe run over an already-broken suite is not conclusive.
4. **If the fix is writing a test**, the source becomes `bun-test-build`.

---

## Example

A monorepo with 180 tests and green CI. The probes find a file that **never ran**, a `coverageThreshold` on `statements` (which does not fail), `-u` in CI, a committed `.only`, and `--randomize` failing while `--isolate` passes — the signature of leakage through the shared global. The fix for the leakage is **one line in the preload**, not file by file.

Full review: `.claude/skills/bun-test-review/references/example-review.md`.

---

## Related

- [Bun - Tests](.claude/docs/bun/bun-tests.md) — source of this skill: § 2, § 5.1, § 6, § 6.1, § 7
- `bun-test-build` — the sibling skill
- `test-review` · `test-diagnose` — the concept layer
- `playwright-review` — the equivalent audit in E2E
- `react-review` · `drizzle-review` — where the finding format comes from

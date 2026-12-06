# Test Fundamentals — guided reference

> The tool-agnostic layer of testing: what a test is for, at which level it goes, what it may replace with a double, how it waits, how a suite stays trustworthy, and how the work is organized. Every tool skill (`bun-test-*`, `playwright-*`, `storybook-write`, `test-scope`) says **how** in its tool; the **what** and the **why** are here, as the `TS-*` rules, and are cited, never rewritten.
>
> Source: the seven notes of [Teste de Software](../../referencias/teste-de-software.md) (pt-BR), which stay canonical for the reasoning, the examples and the sources. This doc carries their rules in English with the same IDs.

---

## 1. How to use this doc

### For a human

Read § 2 for the model, § 3 for the decisions, § 4 for the rules a review can cite.

### For a coding agent

Load § 2 and § 4 always. Load the § 3 tree of the decision at hand. The skill that applies this doc is `test-fundamentals`; the tool skills cite the IDs of § 4.

### Conventions

- `MUST` and `NEVER` are normative.
- **†** marks a decision of the source notes: consistent with their sources, not dictated by them.
- Three IDs are aliases of a canonical rule (§ 4.8). Cite the canonical one.

---

## 2. Mental model

1. **A test answers one question: what can go wrong here.** Without that sentence there is no way to judge whether the test is worth its cost (`TS-CORE-01`).
2. **Level is cost.** Each assertion lives at the cheapest level that still catches the defect (`TS-CORE-02`). Unit is cheapest, the browser most expensive; the browser proves only what needs it.
3. **A double replaces what the test does not prove.** If the real dependency diverged and the test should break, it must not be a double (`TS-CORE-03`).
4. **Green means the assertions that ran passed.** It does not mean they can fail. A test proves something only if breaking the code turns it red (`TS-TEC-08`, `TS-SUI-04`).
5. **A suite is a system.** Determinism, isolation, data ownership and honest waits make it trustworthy; a flaky test is a defect of the suite, and a retry hides it (`TS-SUI-01`, `TS-CORE-04`, `TS-SUI-03`).
6. **Coverage finds what was not tested; it is never the target** (`TS-CORE-05`, `TS-TEC-07`).
7. **A green suite is not a fit product.** Validation with people does not come from automated tests (`TS-CORE-08`).

---

## 3. Decision trees

### 3.1 Which level

```
What must be true can be checked…
├── in a pure function, no I/O ............................ unit
├── only with data: a query, a transaction, a constraint ... integration, real controlled database (TS-DUB-08)
├── at a route: status, body, refusal, access .............. integration, through the server's own handler
├── as a component's visual state .......................... component (a story), never an E2E that navigates to it (TS-NIV-07)
└── only with real focus, navigation between pages, or
    browser → app server → api with a session ............... browser (E2E), a critical journey only (TS-NIV-02)
```

- A business rule in E2E belongs one level down (`TS-NIV-02`).
- An E2E that needs a heavy double is an integration test at the wrong level: move it down (`TS-DUB-06`).
- A defect caught at a high level gets a lower-level test that diagnoses it (`TS-NIV-03`).
- Size and scope are different axes: scope is how much code is verified, size is how much resource is consumed (`TS-NIV-06`).

### 3.2 Which double

```
The collaborator…
├── is what the test proves ............................... real (TS-CORE-03)
├── crosses a process boundary (network, disk, clock, db)
│   in a small test ....................................... replace it (TS-NIV-05)
│   ├── clock or randomness ............................... replace at every level, E2E included (TS-DUB-05)
│   └── persistence, when a controlled real db is viable .. keep it real (TS-DUB-08)
└── is own code in the same process ....................... real, unless justified (TS-NIV-05)
```

- Name the double: dummy, stub, fake, mock or spy (`TS-DUB-01`).
- Check state by default; check behavior only when the effect is the output (`TS-DUB-04`).
- A response shape is derived from the source's exported type, never retyped (`TS-DUB-07`).
- A fake that stands in for a real system declares its contract fidelity (`TS-DUB-03`).

### 3.3 Which cases

| The rule's shape | Technique | Rule |
| --- | --- | --- |
| a range or a size limit | boundary values: just below, minimum, maximum, just above | `TS-TEC-01` |
| groups the system should treat alike | equivalence classes, the invalid ones included | `TS-TEC-02` |
| a collection | empty, one element, the maximum | `TS-TEC-03` |
| behavior that depends on the previous state | state transition, the invalid transitions included | `TS-TEC-04` |
| many independent parameters | pairwise or risk, never an arbitrary pick | `TS-TEC-09` |
| a flow with several states | loading, empty, success, error, recovery, by risk | `TS-TIPO-02` |

### 3.4 Is the test good enough

```
Break the code under test on purpose (never the expected value):
├── something turns red ................ the assertion detects the break (TS-TEC-08, TS-SUI-04)
└── nothing turns red .................. the assertion does not exist; a test no plausible defect can fail is deleted (TS-SUI-10)
```

Break it where no one else's work is: a scratch copy, or a change reverted before finishing with a clean diff confirmed. A judge who did not write the code breaks it in a scratch copy only.

### 3.5 A flaky test

```
Red, then green with no change
├── it is a defect of the suite, with a bug's priority ...... TS-CORE-04
├── a retry is never the fix ................................ TS-SUI-03
└── look for, in order:
    ├── a fixed-time wait .................................... TS-SUI-07
    ├── shared or pre-existing data .......................... TS-SUI-05
    ├── state cleaned by the next test, not the one that dirtied it  TS-SUI-08
    ├── a resource shared across workers ..................... TS-SUI-09
    └── order or parallel dependence ......................... TS-SUI-01
```

The tool skill names the probes (seeds, isolation, repeat) and reads the trace.

### 3.6 The shape and health of a suite

| Question | Measure | Rule |
| --- | --- | --- |
| Is the mass in E2E? | count of tests and time per level | `TS-NIV-04` |
| Pyramid or trophy? | where the complexity lives, per module | `TS-NIV-08` |
| Does the suite detect breaks? | deliberate breaks or mutation, not coverage | `TS-SUI-04`, `TS-CORE-05` |
| How flaky is it? | red-then-green rate over reruns | `TS-CORE-04` |
| What is skipped? | each `skip` and `fixme` with a reason and a date or issue | `TS-SUI-11` |
| What escapes? | defects found after release per release | `TS-PROC-10` |
| Is the static layer counted? | type check and lint in the strategy | `TS-TIPO-08` |

---

## 4. Rules

### 4.1 `TS-CORE-*` — the principles that survive any tool

| ID | Rule |
| --- | --- |
| `TS-CORE-01` | Before a test is written, the sentence "what can go wrong here" **MUST** exist. A test without it **NEVER**: there is no way to judge whether it is worth its cost. † |
| `TS-CORE-02` | Each assertion **MUST** live at the cheapest level that still catches the defect. Checking in E2E a conditional already checked in a unit test **NEVER**. |
| `TS-CORE-03` | **NEVER** replace with a double what the test exists to prove. The criterion: if the real dependency diverged, should this test break? |
| `TS-CORE-04` | A flaky test **MUST** be treated as a defect of the suite, with the priority of a bug. Living with flaky tests **NEVER**. |
| `TS-CORE-05` | Coverage is **NEVER** a target. It is a symptom; the question is whether the assertion detects the break. |
| `TS-CORE-06` | A defect found in production **MUST** produce a test that catches it, at the cheapest level that catches it. † |
| `TS-CORE-07` | A test **MUST** observe observable behavior, **NEVER** an implementation detail, unless the detail is itself the contract under test. |
| `TS-CORE-08` | A green suite is **NEVER** evidence of fitness for the user. That is validation, and it does not come from automated tests (absence-of-errors fallacy). |

### 4.2 `TS-NIV-*` — levels and scope ([Níveis e Escopo](../../referencias/teste-de-software-niveis-e-escopo.md))

| ID | Rule |
| --- | --- |
| `TS-NIV-01` | Alias of `TS-CORE-02`. |
| `TS-NIV-02` | E2E **MUST** cover a critical journey. A business rule in E2E **NEVER**: it belongs to the unit level. |
| `TS-NIV-03` | A defect caught by a high-level test **MUST** produce a lower-level test that diagnoses it. |
| `TS-NIV-04` | The shape of the suite is **NEVER** an ice-cream cone (the mass in E2E). Pyramid and trophy disagree on where the mass goes; neither tolerates the inverted shape. |
| `TS-NIV-05` | A collaborator that crosses a process boundary (network, disk, clock, database) **MUST** be replaced in a small test. A collaborator that is own code in the same process **MUST** stay real, unless justified. † |
| `TS-NIV-06` | Test size and test scope are **NEVER** the same thing: scope is how much code is **verified**, size is how much resource is **consumed**. |
| `TS-NIV-07` | A component's visual state **MUST** be verified at the component level, **NEVER** by an E2E that navigates to the screen. † |
| `TS-NIV-08` | The proportion model (pyramid or trophy) **MUST** be chosen by where the complexity lives, inside the functions or between the pieces, and the choice holds per module, not per repository. † |
| `TS-NIV-09` | A contract guaranteed by a shared type **NEVER** spares checking behavior on error: the type guarantees the shape, not that the real response respects it. † |

### 4.3 `TS-TIPO-*` — types and quality attributes ([Tipos e Atributos de Qualidade](../../referencias/teste-de-software-tipos-e-atributos-de-qualidade.md))

| ID | Rule |
| --- | --- |
| `TS-TIPO-01` | "Which kind of test is missing?" **MUST** be answered per axis (level, objective, attribute, technique). The question without an axis is **NEVER** actionable. † |
| `TS-TIPO-02` | Every observable state of a flow (loading, empty, success, error, recovery) **MUST** have coverage proportional to its risk. Covering only the happy path **NEVER**. † |
| `TS-TIPO-03` | Regression testing and retesting are **NEVER** synonyms: a retest confirms **one** fixed defect; regression checks that the rest still works. |
| `TS-TIPO-04` | A defect fix **MUST** trigger regression, not only a retest of the ticket. † |
| `TS-TIPO-05` | A non-functional attribute that is a requirement **MUST** have a numeric criterion and a test that measures it. "It must be fast" is **NEVER** a requirement. † |
| `TS-TIPO-06` | A performance requirement **MUST** be stated as a percentile. An average **NEVER**: it hides the tail, which is the experience of whoever complains. † |
| `TS-TIPO-07` | An automated accessibility or security scan is **NEVER** declared as coverage of the attribute: it catches one class of problem, and that **MUST** be said. |
| `TS-TIPO-08` | The static layer (types, lint) **MUST** be counted as testing in the strategy: it is the cheapest and runs earliest. † |
| `TS-TIPO-09` | Exploratory testing is **NEVER** replaceable by an automated suite: the suite detects reintroduction, exploration discovers. Every exploratory finding **MUST** become an automated case. |

### 4.4 `TS-TEC-*` — case design techniques ([Técnicas de Design de Caso](../../referencias/teste-de-software-tecnicas-de-design-de-caso.md))

| ID | Rule |
| --- | --- |
| `TS-TEC-01` | An input with a range or a size limit **MUST** get boundary value analysis. Testing only the happy path **NEVER**. |
| `TS-TEC-02` | Equivalence partitioning **MUST** cover the **invalid** classes, not only the valid ones. |
| `TS-TEC-03` | A collection **MUST** have a case for empty, one element and the maximum allowed. † |
| `TS-TEC-04` | A state machine **MUST** have a case for an **invalid** transition, not only the valid ones. † |
| `TS-TEC-05` | Statement and branch coverage are **NEVER** the same thing: 100% statement coverage with an `if` whose false branch never ran is possible. |
| `TS-TEC-06` | High cyclomatic complexity **MUST** be treated as a reason to refactor before testing, not as a number of cases to write. † |
| `TS-TEC-07` | Coverage **MUST** be used to find what is **not** covered, **NEVER** as a target number. |
| `TS-TEC-08` | Before a set of tests is declared enough, the code **MUST** be broken on purpose to confirm something turns red. † |
| `TS-TEC-09` | A combination of many independent parameters **MUST** be reduced by an explicit criterion (pairwise or risk), **NEVER** by an arbitrary pick of a few combinations. † |

### 4.5 `TS-DUB-*` — test doubles ([Dublês de Teste](../../referencias/teste-de-software-dubles-de-teste.md))

| ID | Rule |
| --- | --- |
| `TS-DUB-01` | A double **MUST** be called by its right name: dummy, stub, fake, mock or spy. Calling everything a "mock" **NEVER**, because it erases the next question. |
| `TS-DUB-02` | Alias of `TS-CORE-03`. |
| `TS-DUB-03` | A fake that replaces a real system **MUST** declare its contract fidelity. An unfaithful fake **NEVER** serves to verify a contract. |
| `TS-DUB-04` | State verification **MUST** be the default. Behavior verification only when the effect **is** the output and there is no observable state. † |
| `TS-DUB-05` | The clock and randomness **MUST** be replaced at every level, E2E included: determinism is bought here, cheaply. |
| `TS-DUB-06` | An E2E that needs a heavy double **MUST** be recognized as an integration test at the wrong level, and moved down. † |
| `TS-DUB-07` | A double that reproduces the shape of a response **MUST** derive it from the type the source exports. A shape retyped by hand **NEVER**. † |
| `TS-DUB-08` | Persistence is **NEVER** replaced by a repository fake when a controlled real database is viable: transactions, constraints and cascades are exactly what the fake lacks. † |

### 4.6 `TS-PROC-*` — process and artifacts ([Processo e Artefatos](../../referencias/teste-de-software-processo-e-artefatos.md))

| ID | Rule |
| --- | --- |
| `TS-PROC-01` | A requirement **MUST** have a verifiable acceptance criterion before it enters development. An ambiguous requirement is **NEVER** ready. † |
| `TS-PROC-02` | A test strategy and a test plan are **NEVER** the same artifact: the strategy is policy, lasting and organizational; the plan belongs to a project or a release. |
| `TS-PROC-03` | Each quality gate **MUST** have a declared, verifiable exit criterion. † |
| `TS-PROC-04` | Severity and priority are **NEVER** the same thing: severity is technical impact (from testing), priority is the order of the fix (from the business). |
| `TS-PROC-05` | A defect **MUST** be verified by someone who did not fix it. `Fixed` is **NEVER** `Verified`. |
| `TS-PROC-06` | A defect report **MUST** contain reproduction steps, expected result, actual result and environment. Without them it is **NEVER** a report, only a warning. † |
| `TS-PROC-07` | `Deferred` **MUST** carry a date or a release. A deferral with no deadline **NEVER**: it is forgetting with a nice name. † |
| `TS-PROC-08` | A defect reopened repeatedly **MUST** trigger a root-cause analysis, **NEVER** another point fix. † |
| `TS-PROC-09` | Test effort **MUST** be allocated by risk (probability × impact), **NEVER** spread evenly: defects cluster. |
| `TS-PROC-10` | The escape rate **MUST** be the preferred tracking metric over coverage. † |

### 4.7 `TS-SUI-*` — suite reliability ([Confiabilidade da Suíte](../../referencias/teste-de-software-confiabilidade-da-suite.md))

| ID | Rule |
| --- | --- |
| `TS-SUI-01` | A test **MUST** be deterministic: same input, same result, in any order and in parallel. |
| `TS-SUI-02` | Alias of `TS-CORE-04`. |
| `TS-SUI-03` | A retry is **NEVER** a fix for flakiness. It is an anesthetic, and it masks the false red and the true red alike. |
| `TS-SUI-04` | Assertion quality **MUST** be measured by break detection (mutation, or a deliberate manual break), **NEVER** by coverage. |
| `TS-SUI-05` | Each test **MUST** create its own data, with a unique identifier. Depending on shared pre-existing data **NEVER**. |
| `TS-SUI-06` | A test that breaks on a refactor with no behavior change **MUST** be treated as a defect of the test, not of the refactor. |
| `TS-SUI-07` | A wait **MUST** be for an observable condition, **NEVER** for a fixed time. |
| `TS-SUI-08` | State cleanup **MUST** happen in the teardown of the test that dirtied it, **NEVER** in the setup of the next one. † |
| `TS-SUI-09` | A resource contended under parallelism (port, file, database, account) **MUST** be allocated per worker. |
| `TS-SUI-10` | A test that no plausible defect can fail **MUST** be deleted. † |
| `TS-SUI-11` | `skip` and `fixme` **MUST** carry a reason and a deadline or an issue. † |

### 4.8 Canonical IDs

| Principle | Canonical | Alias |
| --- | --- | --- |
| Push the assertion to the cheapest level | `TS-CORE-02` | `TS-NIV-01` |
| Do not double what the test proves | `TS-CORE-03` | `TS-DUB-02` |
| Flaky is a defect, not an inconvenience | `TS-CORE-04` | `TS-SUI-02` |

`TS-CORE-05` (coverage is not a target) and `TS-SUI-04` (break detection measures what coverage does not) are not aliases: the first forbids a target, the second prescribes the substitute metric.

**Count:** 64 rules in seven families: CORE 8, NIV 9, TIPO 9, TEC 9, DUB 8, PROC 10, SUI 11.

---

## 5. Who applies what

| Need | Skill |
| --- | --- |
| the level, the cases, whether a set is enough, the shape and health of a suite | `test-fundamentals` |
| the tree of cases, stable IDs, the criterion × proof matrix, smoke and regression lists | `test-management` |
| a `bun test` file, its doubles, clock and DOM | `bun-test-build`, `bun-test-review` |
| a browser journey | `playwright-build`, `playwright-review`, `playwright-diagnose` |
| a story and its `play` | `storybook-write` |
| running only one folder's tests | `test-scope` |

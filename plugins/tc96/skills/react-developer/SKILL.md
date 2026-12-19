---
name: react-developer
description: Writes new React code (component, custom Hook, feature) by answering three structural questions before any JSX, choosing APIs through decision trees and self-checking. Not for review (react-review), placement (react-structure), forms.
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-patterns.md
  - ../../docs/react/react-rules-of-react.md
  - ../../docs/react/react-js.md
tags:
  - skill
  - react
rules:
  - REACT-ASYNC
  - REACT-CALL
  - REACT-DOM
  - REACT-EFFECT
  - REACT-FORM
  - REACT-HOOK
  - REACT-PAT
  - REACT-PERF
  - REACT-PURE
  - REACT-REF
  - REACT-RSC
  - REACT-STATE
  - REACT-UTIL
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# react-developer

Write new React code, or rewrite it deeply enough that the structure is being decided again: answer three structural questions in writing before any JSX, choose each API through the decision trees instead of habit, avoid the reflexes that produce violations, and run the executable self-check before delivering. It cites `REACT-*` IDs and holds no rule text: [React - Patterns](../../docs/react/react-patterns.md) decides structure, [React - Rules of React](../../docs/react/react-rules-of-react.md) is the normative base and [React.js](../../docs/react/react-js.md) holds the trees and rules.

## References

Each is opened only by the step that names it. Never load every satellite note at once.

| File | Holds | Read at |
| --- | --- | --- |
| [React.js](../../docs/react/react-js.md) § 2, § 5, § 6 + § 6.1 | the mental model, the decision trees, the rules | always |
| [React - Rules of React](../../docs/react/react-rules-of-react.md) | the normative base; keep it loaded while writing | always |
| [React - Patterns](../../docs/react/react-patterns.md) §§ 1-3 | the three questions, state placement, composition | step 1 |
| the satellite note of the API touched, found through [React.js](../../docs/react/react-js.md) § 4 | the API's rules | step 2, on demand |
| [decision-trees.md](references/decision-trees.md) | which tree to walk, path mistakes, short exits | step 2 |
| [ai-habits.md](references/ai-habits.md) | the reflexes that produce violations, seven sections | step 3 |
| [self-check.md](references/self-check.md) | the three passes; § Before the first line | step 0; step 4 |
| [id-map.md](references/id-map.md) | ID to note; the aliases that must not leave the docs | step 3, before citing |
| [example-invoice-dashboard.md](references/example-invoice-dashboard.md) | three owners (server, URL, panel) and a derivable total: one `useState`, no `useEffect`, against four and two in the intuitive version | step 1 |
| [example-server-boundary.md](references/example-server-boundary.md) | writes, a Server Function, validation and boundaries | step 3, for a write |
| [example-antipattern-fixed.md](references/example-antipattern-fixed.md) | the same component before and after, defect by ID | step 3 |
| `scripts/self-check.sh` | the executable self-check of step 4 | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Is existing code correct? | `react-review`. |
| Where the file lives, who imports whom | `react-structure`, decided before the first file of a feature. |
| A form with validation, conditionals, field arrays | `react-form`. |
| A component confirmed slow | `react-audit` (measures before optimizing). |
| Writing faster code, composition, waterfalls | `react-best-practices`. |
| Data from a server that someone else can change | `tanstack-query`. |
| State that belongs to the URL: filter, tab, page | `tanstack-router`. |
| Story, interaction test | `storybook-test`. |
| Which level a test belongs to, writing it | `test-design`, then `bun-test-build` or `playwright-build`. |
| API route and schema, HTTP contract | `elysia-build`, `http-contract`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

Optimism has one owner: data in Query's cache goes through the mutation, with snapshot and rollback; `useOptimistic` is only for what has no cache. Stacking both violates `REACT-FORM-07`.

## Steps

### 0. Two checks that change the code

Run them before the first line ([self-check.md](references/self-check.md) § *Before the first line*):

- **React Compiler active?** If yes, do not hand-write `memo`/`useMemo`/`useCallback` (`REACT-PERF-02`).
- **Lint net present?** `eslint-plugin-react-hooks`, or Biome with `linter.domains.react` on. Without it, say so in the delivery.

### 1. Three structural questions, in writing

Order matters: choosing composition before data ownership produces prop drilling.

1. **Whose data is this?** → state placement ([React - Patterns](../../docs/react/react-patterns.md) § 2).
2. **Who supplies the variable content?** → composition (§ 3).
3. **Where should a failure or a wait stop?** → Error Boundary, `<Suspense>`, `'use client'`, the server (§ 6).
   A boundary only catches what throws below it. When a route loader fetches the data, its failure surfaces at the route's `errorComponent`, never at an Error Boundary inside the component; put the retry UI where the throw lands (`tanstack-router`).

One sentence each, before any JSX. If 1 has no answer, the data's origin is undefined, and that is the problem to raise, not to code around.

### 2. Choose the API through the trees

Walk the tree in [React.js](../../docs/react/react-js.md) § 5; path mistakes and short exits are in [decision-trees.md](references/decision-trees.md).

| Symptom | Tree |
| --- | --- |
| "I need to store a value" | *Where do I keep a value?* — first where the data comes from, then which component |
| "I need a side effect" | *Where does a side effect run?* — first: does it respond to an interaction? |
| "the UI freezes" | *The UI freezes during an update* — the order is normative and does not start with memoization |
| "something async" | *I need to handle something asynchronous* |

Then confirm the API's package ([React.js](../../docs/react/react-js.md) § 3) and open only its satellite (§ 4). Before reaching for a raw primitive, check § 8: remote data, cache, URL state, boundary validation and hot global state already have an owner in this stack.

### 3. Write

Three anchors decide nearly everything ([React.js](../../docs/react/react-js.md) § 2): a component is a pure function of its inputs; state is a snapshot, not a variable; an Effect synchronizes with an external system, it is not "code that runs afterwards". Write TypeScript by default.

Avoid the reflexes in [ai-habits.md](references/ai-habits.md). The five in almost all generated code:

| Habit | Instead | Rule |
| --- | --- | --- |
| `fetch` inside `useEffect` | a data-fetching library (§ 8) | `REACT-EFFECT-06` |
| `useState` + `useEffect` for a computable value | compute in render, in the owner | `REACT-PAT-01` |
| `useState` for filter, tab, page | the router's typed search params | `REACT-PAT-10` |
| memoization "just in case" | measure first; check the Compiler | `REACT-PERF-01`, `REACT-PERF-02` |
| one Error Boundary at the root | a boundary per feature, beside each data `<Suspense>` | `REACT-PAT-06`, `REACT-ASYNC-08` |

Cite only canonical IDs; [id-map.md](references/id-map.md) lists the aliases that must not leave the docs.

### 4. Self-check before delivering

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" <dir-you-wrote>
```

Any non-trivial derivation (a filter, a total, a status rule) lives in a pure function in the feature and gets a unit test, in the project's runner (`bun-test-build`). It is the cheapest proof the render logic is right, and it needs no DOM.

Then the three passes in [self-check.md](references/self-check.md): the normative checklist ([React - Rules of React](../../docs/react/react-rules-of-react.md) § 5), the habits table, and three questions — does every `useState` survive the state tree, does every `useEffect` sync with a nameable external system, does every memoization have a measurement? A "no" is fixed before delivery, never shipped with a caveat.

Deliver with: the three step 1 answers, the code, the self-check output pasted verbatim in a code block (a summary like "all clean" is not evidence), the test result, and anything left unverified.

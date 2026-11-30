---
name: react-hook
description: 'Writes a custom React Hook and chooses the right built-in Hook, citing `REACT-HK-*` for new rules and the existing `REACT-HOOK-*`, `REACT-EFFECT-*`, `REACT-REF-*`, `REACT-UTIL-*` and `REACT-STATE-*` IDs for the rest. Use for "should this be a Hook", "which Hook do I use for this", "write a useX Hook", "share state between parts with a provider", "useEffectEvent or a ref", "reset state when a prop changes", "subscribe to a browser API", "make the Hook return a stable API", or before adding an Effect inside a Hook. Walks four steps: is it a Hook at all, which built-in, the shape of the interface, a self-check with executable probes. Not for performance practices (react-best-practices), bundle splitting and Suspense (react-bundle), forms (react-form), file placement (react-structure), a verdict on a diff (react-review), remote-data Hooks (tanstack-query owns them and wins) or route Hooks (tanstack-router).'
source: "[React - Hook Authoring](../../docs/react/react-hook-authoring.md)"
docs:
  - /reactjs/react.dev
tags:
  - skill
  - react
  - hooks
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "$HOME/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# react-hook

> **Source:** [React - Hook Authoring](../../docs/react/react-hook-authoring.md). This skill holds no rule text; what the note says wins. Rules that already have an ID live in their own note and are cited, never restated.
> **API surface:** Context7 `/reactjs/react.dev`. Invoked as `tc96:react-hook`.

## Scope

| The question is… | Go to |
| --- | --- |
| writing a custom Hook, choosing a built-in Hook | **this skill** |
| performance practices, memoization, re-render cost | `react-best-practices` |
| bundle size, code splitting, Suspense boundaries | `react-bundle` |
| a form | `react-form` |
| where the file lives | `react-structure` |
| a verdict on a diff | `react-review` |
| a Hook that reads or caches remote data | `tanstack-query` (wins) |
| a Hook that reads the route, params or search | `tanstack-router` |

## Load

```
ALWAYS                  note § 1 · references/decision-table.md · references/id-map.md
SHARING STATE           note § 3 (REACT-HK-01) + REACT-BP-34
A CALLBACK READS FRESH VALUES   note § 4 (REACT-HK-02)
RESETTING STATE         note § 5 (REACT-HK-03)
RETURNING FUNCTIONS     note § 6 (REACT-HK-04)
AN EXTERNAL SOURCE      note § 7 (REACT-HK-05)
A RULE CLASHES WITH ANOTHER SKILL   references/precedence.md
NEVER                   restate a rule that has an ID elsewhere
```

References: `decision-table.md` (need to ID), `precedence.md` (who wins), `id-map.md` (ID to note and section, generated).

## Routing by task

| Task | Steps |
| --- | --- |
| write a new `useX` | 1 → 2 → 3 → 4 |
| pick the built-in Hook for a need | 2 |
| parts share state through a provider | 3 (`REACT-HK-01`) → 4 |
| a callback must see the latest props | 2 → 3 (`REACT-HK-02`) → 4 |
| review a Hook someone wrote | 4, then hand the verdict to `react-review` |

## Step 1 — Is it a Hook at all

Pure, stateless logic is a function, not a Hook (`REACT-HOOK-05`). A Hook is named for the feature's intent (`REACT-HOOK-04`). If the data is remote, stop: `tanstack-query` owns it. If it reads the route, stop: `tanstack-router`.

## Step 2 — Which built-in Hook

Open `${CLAUDE_SKILL_DIR}/references/decision-table.md`, find the need, follow the ID. Before anything that memoizes, check whether the React Compiler is active (`REACT-PERF-02`).

## Step 3 — Shape the interface

1. Shared by several parts: one `{ state, actions, meta }` interface, the provider picks the implementation (`REACT-HK-01`, placement `REACT-BP-34`).
2. A callback called from a handler or an async action: ref updated in an Effect, not `useEffectEvent` (`REACT-HK-02`).
3. State that resets on an identity change: `key`, not an Effect (`REACT-HK-03`).
4. Returned functions keep their identity (`REACT-HK-04`). The return stays small (`REACT-HOOK-06`).
5. An external source: `useSyncExternalStore` (`REACT-HK-05`, `REACT-UTIL-03`, `REACT-UTIL-04`).

## Step 4 — Self-check

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

Pass the narrowest target the diff allows. A probe points; it is **not a finding**. A finding needs the passage read and a `file:line`. Probes only cover the shapes grep can see.

Report:

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Hook Authoring § <section>.
```

An ID exists elsewhere: cite the canonical one. Never cite an alias from [React.js](../../docs/react/react-js.md) § 6.2. No ID: "Suggestions (no rule)". **Never invent a `REACT-HK-*`.** Declare what was not verified.

After editing the note, run:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/generate-id-map.sh"
bash "${CLAUDE_SKILL_DIR}/scripts/check-consistency.sh"
```

## Neighbors

| Layer | Skill |
| --- | --- |
| performance practices | `react-best-practices` |
| bundle, Suspense | `react-bundle` |
| forms | `react-form` |
| file placement | `react-structure` |
| verdict on a diff | `react-review` |
| remote data | `tanstack-query` |
| routes | `tanstack-router` |

## Precedence

`tanstack-query` wins on remote-data Hooks, `tanstack-router` on route Hooks, `react-best-practices` on render cost. Detail in `${CLAUDE_SKILL_DIR}/references/precedence.md`.

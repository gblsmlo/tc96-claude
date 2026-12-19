---
name: react-hook
description: Writes a custom React Hook and chooses the built-in Hook, citing REACT-HK-* and the existing REACT-* Hook IDs. Not for performance (react-best-practices), bundles (react-bundle), forms (react-form) or placement (react-structure).
docs:
  - /reactjs/react.dev
  - ../../docs/react/react-hook-authoring.md
  - ../../docs/react/react-js.md
tags:
  - skill
  - react
  - hooks
rules:
  - REACT-ASYNC
  - REACT-BP
  - REACT-EFFECT
  - REACT-FORM
  - REACT-HK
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

# react-hook

Write a custom Hook and choose the right built-in Hook: decide whether it is a Hook at all, pick the built-in, shape the interface and self-check with executable probes. The skill holds no rule text: [React - Hook Authoring](../../docs/react/react-hook-authoring.md) wins, and a rule that already has an ID elsewhere is cited, never restated. Invoked as `tc96:react-hook`.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [React - Hook Authoring](../../docs/react/react-hook-authoring.md) § 1 | how to use the note | always |
| [decision-table.md](references/decision-table.md) | need to built-in Hook to ID | step 2 |
| [id-map.md](references/id-map.md) | ID to note and section, generated | step 4, before citing |
| [React - Hook Authoring](../../docs/react/react-hook-authoring.md) § 3 | sharing state: `REACT-HK-01`, with `REACT-BP-34` | step 3 |
| [React - Hook Authoring](../../docs/react/react-hook-authoring.md) § 4 | a callback that reads fresh values: `REACT-HK-02` | step 3 |
| [React - Hook Authoring](../../docs/react/react-hook-authoring.md) § 5 | resetting state: `REACT-HK-03` | step 3 |
| [React - Hook Authoring](../../docs/react/react-hook-authoring.md) § 6 | returned functions: `REACT-HK-04` | step 3 |
| [React - Hook Authoring](../../docs/react/react-hook-authoring.md) § 7 | an external source: `REACT-HK-05` | step 3 |
| [precedence.md](references/precedence.md) | who wins when a rule meets another skill | on a clash |
| `scripts/probes.sh`, `scripts/generate-id-map.sh`, `scripts/check-consistency.sh` | the probes of step 4; regenerate the map and check IDs after editing the note | step 4; after editing the note |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Performance practices, memoization, re-render cost | `react-best-practices` wins. |
| Bundle size, code splitting, Suspense boundaries | `react-bundle`. |
| A form | `react-form`. |
| Where the file lives | `react-structure`. |
| A verdict on a diff | `react-review`. |
| A Hook that reads or caches remote data | `tanstack-query` wins; stop. |
| A Hook that reads the route, params or search | `tanstack-router` wins; stop. |
| Any other clash | [precedence.md](references/precedence.md) decides. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

| Task | Run |
| --- | --- |
| write a new `useX` | steps 1 to 4 |
| pick the built-in Hook for a need | step 2 |
| parts share state through a provider | step 3 (`REACT-HK-01`), then 4 |
| a callback must see the latest props | steps 2, 3 (`REACT-HK-02`), 4 |
| review a Hook someone wrote | step 4, then hand the verdict to `react-review` |

### 1. Is it a Hook at all

Pure, stateless logic is a function, not a Hook (`REACT-HOOK-05`). A Hook is named for the feature's intent (`REACT-HOOK-04`). If the data is remote, stop: `tanstack-query` owns it. If it reads the route, stop: `tanstack-router`.

### 2. Which built-in Hook

Open [decision-table.md](references/decision-table.md), find the need, follow the ID. Before anything that memoizes, check whether the React Compiler is active (`REACT-PERF-02`).

### 3. Shape the interface

1. Shared by several parts: one `{ state, actions, meta }` interface, the provider picks the implementation (`REACT-HK-01`, placement `REACT-BP-34`).
2. A callback called from a handler or an async action: ref updated in an Effect, not `useEffectEvent` (`REACT-HK-02`).
3. State that resets on an identity change: `key`, not an Effect (`REACT-HK-03`).
4. Returned functions keep their identity (`REACT-HK-04`). The return stays small (`REACT-HOOK-06`).
5. An external source: `useSyncExternalStore` (`REACT-HK-05`, `REACT-UTIL-03`, `REACT-UTIL-04`).

### 4. Self-check

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <target>
```

Pass the narrowest target the diff allows. A probe points; it is not a finding: a finding needs the passage read and a `file:line`. Probes only cover the shapes grep can see.

Report:

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React - Hook Authoring § <section>.
```

An ID exists elsewhere: cite the canonical one. Never cite an alias from [React.js](../../docs/react/react-js.md) § 6.2. No ID: "Suggestions (no rule)". Never invent a `REACT-HK-*`. Declare what was not verified. After editing the note, run `scripts/generate-id-map.sh`, then `scripts/check-consistency.sh`.

## Related skills

| Layer | Skill |
| --- | --- |
| performance practices | `react-best-practices` |
| bundle, Suspense | `react-bundle` |
| forms | `react-form` |
| file placement | `react-structure` |
| verdict on a diff | `react-review` |
| remote data | `tanstack-query` |
| routes | `tanstack-router` |

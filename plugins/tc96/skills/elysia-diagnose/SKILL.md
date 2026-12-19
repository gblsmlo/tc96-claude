---
name: elysia-diagnose
description: "Finds why an Elysia hook, plugin, guard or onError misses a route: order, scope, dedup, phase, async registration, state. Proves it with an AST probe and a scope test (ELYSIA-LIFE, CORE IDs). New code is elysia-build; CORS is http-diagnose."
tags:
  - skill
  - elysia
  - backend
docs:
  - /websites/elysiajs
  - ../../docs/elysia/elysia-lifecycle-and-plugins.md
  - ../../docs/elysia/elysia-routing-and-handler.md
# Before finishing, run bunx tsc --noEmit and bun test; the result goes into the Delivery block.
rules:
  - ELYSIA-APP
  - ELYSIA-CORE
  - ELYSIA-LIFE
  - ELYSIA-TYPE
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/bun-verify.sh" ] && exec "$d/bun-verify.sh"; done; exit 0'''
          timeout: 900
---

# elysia-diagnose

Elysia's lifecycle fails in the quietest way: nothing throws, nothing warns, the route simply does not pass through the hook. Reading the plugin rarely settles it, because `local` and `scoped` produce identical code inside the plugin; the difference exists only in the instance that consumes it. This skill eliminates hypotheses in the order they fail and closes each with evidence: a probe that points, then a test that proves.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [id-map.md](references/id-map.md) | which note and section hold each rule the probe names | step 1, before citing |
| [Lifecycle and plugins](../../docs/elysia/elysia-lifecycle-and-plugins.md) §§ 0, 2, 5 | the "why does my plugin not affect this route" tree (§ 0.3); the body of every `ELYSIA-LIFE-*` rule | step 2, when the probe points at scope, order or a hook phase |
| [Routing and handler](../../docs/elysia/elysia-routing-and-handler.md) §§ 5, 6 | `onError`, 404 in tests, `app.modules` | step 2, when the symptom is `onError`, a 404 in tests or a lazy plugin |
| Context7, the library in `docs:` (topics `lifecycle`, `plugin`, `scope`, `macro`) | API signatures; the rule and its ID come from the notes above | any step, for a signature |
| [probes-and-proof.md](references/probes-and-proof.md) | what each probe finding means, the scope test that separates `local` from `scoped`, the symptoms that are not lifecycle | steps 1 and 3 |
| [example.md](references/example.md) | a whole diagnosis, from the probe to the finding | step 4, for the finding's shape |
| [antipatterns.md](references/antipatterns.md) | the grid: antipattern, what happens, ID, doc section | step 4 |
| `scripts/probes.sh` | version line, then the AST scan (groups `lifecycle` and `route`); `high` is the shape of the defect, `candidate` needs reading, absence is never proved | step 1 |
| `scripts/elysia-scan.mjs` | the AST scan itself, shared by the whole Elysia family | run by `probes.sh` |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `scoped` cross two `.use()`?") | Answer from the lifecycle and plugins note § 5 with the rule ID. Write nothing. |
| Writing a route, a plugin or auth from scratch | `elysia-build`. |
| A validation error, a field that disappears, a header "never sent" | `elysia-schema`. |
| The client gets `unknown`, `null` data, `any`, or a query that never errors | `elysia-eden`. |
| A route missing from `/openapi/json` | `elysia-openapi`. |
| The browser blocks a request (preflight, CORS) | `http-diagnose`. |
| A flaky test in general | `bun-test-review`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Probe before reading.** `bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" .` prints findings with `file:line` and a confidence. Read each finding with probes-and-proof.md.
2. **Eliminate in this order.**

   | # | Hypothesis | Rule |
   | --- | --- | --- |
   | 1 | Order: a hook, `.use()` or `onError` reaches only routes registered after it; `onRequest` is the only global one | `ELYSIA-CORE-01` |
   | 2 | Scope: a plugin's hooks are `local` by default and do not reach the instance that `.use()`s it. `scoped` climbs one level: through an intermediate plugin, that plugin also needs `.as('scoped')`, or the hook is `global` | `ELYSIA-LIFE-01`, `ELYSIA-LIFE-09` |
   | 3 | Dedup: an unnamed plugin used by two instances runs its global hooks twice per request; with `name` they run once | `ELYSIA-LIFE-03` |
   | 4 | Phase: `onRequest` has no `body`, `query`, `params`, `cookie` or `headers`; `derive` runs before validation, so it must not decide access | `ELYSIA-LIFE-04`, `ELYSIA-LIFE-02` |
   | 5 | Error routing: a module's `onError` runs after the parent's handlers registered before `.use()`, so an app catch-all that answers every code swallows the module's codes; a thrown `status(404)` reaches `onError` as `code === 404` | `ELYSIA-CORE-07`, `ELYSIA-CORE-08` |
   | 6 | Async registration: a lazy `import()` plugin exists only after `await app.modules`; an async plugin function still pending at the first request keeps its route 404 for good | `ELYSIA-CORE-10` |
   | 7 | State: `decorate` is shared and immutable by contract; a `store` primitive destructured in the parameter is a snapshot, stale against writes later in the same call | `ELYSIA-LIFE-05`, `ELYSIA-LIFE-06` |

3. **Prove it.** The probe points; a test proves. For scope, the only assertion that separates `local` from `scoped` hits a route of the consuming instance (`ELYSIA-LIFE-08`); the template is in probes-and-proof.md. Use `http://localhost/...` in `app.handle`: a one-label host such as `http://x/` answers 404 for every route and fakes a "the route does not exist" symptom.
4. **Report the finding.** Write every rule ID in full (`ELYSIA-LIFE-01`, never `-01`). Evidence is a test result or the registration order, not an impression.

   ```
   `RULE-ID` - file:line
   Symptom: <what does not happen>
   Evidence: <the test and its output, or the registration order>
   Cause: <one sentence>
   Fix: <the concrete change>
   ```

## Report

Give each finding as step 4 shows (a whole one is in example.md), then end the response with this block, every line filled; a line you cannot fill says why. Say what you did not verify.

```
Changed: <each file, and what it does now>
Rules applied: <each ID written in full, e.g. `ELYSIA-LIFE-01`, with where it applies>
Cause: <the cause, and the test that fails before the fix and passes after>
Checks run:
  $ bunx tsc --noEmit   -> <"clean", or the errors verbatim>
  $ bun test            -> <the summary line verbatim, e.g. "12 pass, 0 fail">
  $ <the skill's self-check, when it ran> -> <its summary>
Not verified: <what no command proved>
```

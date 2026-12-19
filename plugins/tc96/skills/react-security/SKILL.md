---
name: react-security
description: Gives a security verdict on a React app (SPA, Next.js, React Router, Vite): RSC, Server Functions, middleware auth, cache poisoning, SSRF, supply chain. Never fixes. Not for backend APIs (http-review) or React rules (react-review).
docs:
  - references/rules.md
tags:
  - skill
  - react
  - security
---

# react-security

Give a security verdict on a React app: run executable probes, read what they flag, and map each confirmed hit to a `REACT-SEC-*` finding with a fixed level. The skill declares the `REACT-SEC-*` rules and their levels, never fixes (in a review there is no code, no patch and no "Fix:" line; each finding names the owner of the fix, and the "Remedy" lines of the rules are for that owner) and is read-only. Called from `frontend-review` it covers the changed files and adds its findings to the `react-review` report; called directly (`tc96:react-security`) it covers the whole app and uses the report of § Report (direct call). In a diff review, a finding about a dependency version is in scope only when the diff touches `package.json` or a lockfile; otherwise it goes to "Open items" in one line, with its ID and level, so a `blocking` version is never silent.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [rules.md](references/rules.md) | the 17 rules: what, why it is missed, finding when, remedy; the advisories behind them in its front matter | step 3, for each rule hit |
| `../react-review/references/severity.md` | the levels and the verdict effect | step 5 |
| `../react-review/references/report-format.md` | the finding format | step 5 |
| `scripts/probes.sh` | the probes of step 2 | step 2 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| Writing the fix | The owner named per finding. |
| A backend-only API | `http-review`, `backend-review`. |
| The rules of React | `react-review`. |
| Dependencies, lockfile, install scripts | `bun-workspace`. |
| Tests for a fix | `bun-test-build`, `playwright-build`. |
| A rule outside the project's profile | Report it under "Not applicable", never read it. |

## Levels

The levels are those of `../react-review/references/severity.md`. `REACT-SEC-*` IDs are declared here, not in `../react-review/references/id-map.md`; this table is their lookup and is never reclassified.

| Level | Meaning here | Verdict effect |
| --- | --- | --- |
| blocking | unauthenticated code execution, auth bypass, or credential theft at scale | block |
| high | XSS, data exposure or cache poisoning that reaches other users | request changes |
| medium | needs a precondition (user interaction, a specific config, the dev environment) | request changes when systemic (2+ files), otherwise a comment |
| low | a missing defense-in-depth layer with no direct path today | comment |

## Rule index

| ID | Rule | Level | Owner of the fix |
| --- | --- | --- | --- |
| `REACT-SEC-01` | RSC packages without the React2Shell fix | blocking | `tc96:bun-workspace` |
| `REACT-SEC-02` | RSC packages without the DoS / source-exposure fixes | high | `tc96:bun-workspace` |
| `REACT-SEC-03` | Server Function or route `action`/`loader` without its own auth and validation | high | `frontend-builder` |
| `REACT-SEC-04` | Middleware as the only authorization layer | blocking | `frontend-builder` |
| `REACT-SEC-05` | Framework-internal headers reach origin and the cache | high | `frontend-builder` (CDN config) |
| `REACT-SEC-06` | `Host` header trusted or request headers passed to `NextResponse.next` | high | `frontend-builder` |
| `REACT-SEC-07` | Server data passed whole to a Client Component | high | `frontend-builder` |
| `REACT-SEC-08` | Untrusted object spread into JSX props | high | `frontend-builder` |
| `REACT-SEC-09` | URL attribute or navigation from input without a scheme allowlist | high on React ≤18 · medium on React 19 | `frontend-builder` |
| `REACT-SEC-10` | Sanitized HTML transformed before the sink, or a stale DOMPurify | high | `frontend-builder` |
| `REACT-SEC-11` | Markdown from a model or user rendered with unrestricted images/links or raw HTML | high | `frontend-builder` |
| `REACT-SEC-12` | CSS built from input, or secrets in `data-*` | medium | `frontend-builder` |
| `REACT-SEC-13` | SSR state serialized into a `<script>` without escaping | high | `frontend-builder` |
| `REACT-SEC-14` | No Trusted Types enforcement | low | `frontend-builder` |
| `REACT-SEC-15` | Privileged one-click action without a gesture gate | medium | `ui-ux-designer` |
| `REACT-SEC-16` | Dev server bound to the network | medium | `tc96:bun-workspace` |
| `REACT-SEC-17` | Unfrozen installs or unrestricted install scripts | blocking | `tc96:bun-workspace` |

## Steps

1. **Scope.** In `frontend-review`: the changed files. Direct call: `src/` or the app root.
2. **Probe once**, from the app root (where `package.json` is):

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <files-or-dirs...>
   bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" --root <monorepo-root> src server   # CI lives above the app
   ```

   The `PROFILE` block comes first: React major, RSC on or off (from dependencies, never from `'use client'`), Next.js, React Router framework mode, Vite, package manager, CI root. Rules outside the profile print `N/A` with the reason and are not read. Record what no probe sees: hosting (self-hosted or managed) and whether a CDN sits in front.

   Tests, stories, mocks, fixtures and e2e are excluded; `--include-tests` brings them back. Every hit line carries a tag:

   | Tag | Meaning | What to do |
   | --- | --- | --- |
   | `LEAD` | pattern found, no defense next to it | read it; it is a finding only after reading |
   | `DEFENDED` | a defense was found in the file or a local module it imports (sanitizer, URL check, `urlTransform`, frozen install…) | open the named defense and confirm it covers this sink; never report without reading |
   | `READ` | the rule has no reliable probe | read the listed files or config |
   | `N/A` | outside the project's profile | report under "Not applicable" |

3. **Read.** `LEAD` first, by level: blocking, high, medium, low; then confirm each `DEFENDED`. Every time a Server Function or Client Component is in scope, read for `REACT-SEC-03` (auth in the body) and `REACT-SEC-07` (DTO, not a DB row) even without a hit.
4. **Check versions** against the advisory named in the rule (its `docs:` entry in [rules.md](references/rules.md)) before reporting a version finding. The ranges there may lag new releases.
5. **Report.** Same finding format as `react-review`:

   ```
   [BLOCKING] `REACT-SEC-04` — src/middleware.ts:12
   The only session check for /admin lives in middleware; the route handler reads data without one.
   See react-security § REACT-SEC-04 · Owner of the fix: frontend-builder
   ```

## Report (direct call)

```
## react-security — <app> — <date>
Stack: React <v>, RSC <on/off>, <framework> <v>, hosting <...>, CDN <...>

[BLOCKING] `REACT-SEC-01` — package.json:12
react-server-dom-webpack 19.1.0 has no fix for CVE-2025-55182.
See react-security § REACT-SEC-01 · Owner of the fix: tc96:bun-workspace

Not applicable: <IDs and why, e.g. "REACT-SEC-05 — no CDN in front">
Not verified: <IDs whose probe could not run, and what is missing>
Verdict: block | request changes | approve
```

Every finding cites `file:line` or a command output. No evidence, no finding. Never invent an ID.

## Probe accuracy

`evals/fixture-react-security/` holds two labeled projects (a Vite SPA on Bun and a Next.js app with RSC) and `expected.tsv`, the right tag for each rule and file. After changing `probes.sh`, run (source repository only):

```bash
bash evals/harness/test_react_security_probes.sh            # precision and recall of LEAD; DEFENDED and N/A matches
bash evals/harness/test_react_security_probes.sh --verbose  # plus the raw probe output
```

A new false positive found in a real project becomes a fixture file and a row in `expected.tsv` before the probe changes.

## Related skills

| Layer | Skill |
| --- | --- |
| rules of React, the review report format | `react-review` |
| HTTP contract, CORS, statuses of the API | `http-review` |
| dependencies, lockfile, install scripts | `bun-workspace` |
| tests for a fix | `bun-test-build`, `playwright-build` |

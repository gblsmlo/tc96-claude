---
name: web-audit
description: 'Audits the performance and accessibility of any web page in a real browser, with a live widget on the page (LCP, INP, CLS, FCP, TTFB, blocking time, what to fix) that the person watches meanwhile, and returns the findings in order of effect, each with its number, element, fix and web.dev source. Works with the code or with the address alone, and compares before and after. Use when someone wants the indicators of a page or site: "audit this page", "improve our Core Web Vitals", "why is the LCP bad on https://...", "is this site accessible", "run a performance and accessibility audit", "show me the indicators on the screen", "audita a performance desse site", "quero melhorar os índices". Not for an app known to be React (react-audit), one slow interaction in React (react-perf-hunter), a single fact from a local page (browser-inspector), accessibility checks in CI or tests (playwright-bdd, sb-writer), or how a repository is organized (project-audit).'
version: 1.0.0
defines: [WEB-AUDIT]
rules:
  - PERF@^1
  - A11Y@^1
  - BROWSE@^1
  - EVID@^1
argument-hint: "<url or the app to run> | <pages and paths to follow> | <performance, accessibility or both> | <phone or desktop>"
allowed-tools:
  - "Bash(bash ${CLAUDE_SKILL_DIR}/scripts/audit.sh *)"
---

# web-audit

Measure a page while the person watches its numbers, then say what to change first. Performance follows [web.dev/performance](https://web.dev/performance), accessibility [web.dev/accessibility](https://web.dev/accessibility).

| Reference | Holds | Read at |
| --- | --- | --- |
| [references/performance.md](references/performance.md) | what each number means, its limits, the cause and the fix of each reading | step 5 |
| [references/accessibility.md](references/accessibility.md) | what the widget, Lighthouse and only a person can find, and the pass by hand | step 4 |
| [references/result.md](references/result.md) | the saved audit, `result.json`, and the page made from it | step 6 |

## What there is to work with

| The person has | Browser | Findings end at | Fix |
| --- | --- | --- | --- |
| the code, and the app runs here | the audit window, on the local address | `file:line` | on request, step 7 |
| only an address | the audit window, on that address | the element, the file and function that ran | a change described for who has the code |
| a page only their own browser reaches | theirs: they paste `scripts/audit-widget.js` in DevTools, Sources, Snippets, run it, use the page and send what "Copy report" gives | the same | the same |

A page behind a login in the audit window: the person signs in there, in the window. The skill never asks for a password.

## The audit window

Every command goes through one script, one call per command:

```sh
bash ${CLAUDE_SKILL_DIR}/scripts/audit.sh <command> [arguments]
```

| Do | Command |
| --- | --- |
| open and close the window | `start-browser [--allow https://site.example]`, `stop-browser`; `--hidden` opens no window |
| first load, nothing cached | `open <url> [--baseline <name>]` |
| load again, nothing cached, still signed in | `reload 1 [--baseline <name>]` |
| load again, files cached | `load 1 <url> [--baseline <name>]` |
| a phone | `emulate 1 --viewport 390x844x3,mobile,touch --cpuThrottlingRate 4 --networkConditions 'Slow 4G'`, before `open` |
| say on the widget what is going on | `step 1 '<text>'` |
| use the page | `take_snapshot 1`, `click 1 <uid>`, `type_text 1 '<text>'`, `press_key 1 Tab` |
| read, and keep | `report 1 [<name>]` |
| a report the person copied | `read [<name>]`, the text on standard input |
| Lighthouse accessibility | `a11y 1`, or `a11y 1 mobile` |
| the routes the app knows | `routes 1` |
| change to a route inside the app, and what it took | `go 1 <path>` |
| before and after | `compare <name> <name>` |
| save the audit, list the saved ones | `result <audit>`, the audit on standard input; `results` |
| the page of a saved audit | `page <audit> [--open]` |

The page is 1; a sign-in through another site can change the number: `list_pages` gives it. A link that loads a whole new page removes the widget: `load` that address, or `widget 1` when only accessibility matters. Other commands are in [commands.md](../browser-inspector/references/commands.md); the `BROWSE-*` rules hold.

## Steps

1. **Scope.** Which pages (at most three; no list: the first page and the one with the most use), which path on each, phone or desktop. Ask one question only when there is no address and no app. With the code, read the framework and the production build command.
2. **Open the window**, tell the person that it is theirs to look at and to use, and `open` the first page. With the code, serve the production build (`WEB-AUDIT-01`); reuse a server that runs, stop at the end the one you start.
3. **Measure.**
   1. `report 1 <page>-1` when the page is quiet: the load.
   2. Follow the path with clicks and keys: menu, search, filter, open and close, change of route, scroll to the end. Then `report 1 <page>-path`: INP, shifts and slow scripts.
   3. `reload 1` and `report` twice more, before anyone touches the page: a click or a scroll ends the record of the LCP. The value of a metric is the middle of the three (`WEB-AUDIT-02`). The first load after `open` also pays for the connection: with a site that is not local, leave it out and reload three times.
4. **Accessibility.** `a11y 1` in each state that matters (loaded, dialog open, form with errors), then the pass by hand of [accessibility.md](references/accessibility.md) § 3: keyboard, focus, 320 px.
5. **From the number to the cause.** For each metric that is not good, take its largest part and find the cause in [performance.md](references/performance.md) § 3. With the code, open the line. Without it, stop at what the page shows (`WEB-AUDIT-05`).
6. **Order, save and report** (`WEB-AUDIT-06`). `result <audit>` with the shape of [result.md](references/result.md), then the report below. The person asked for the report as a page, or wants to see it: `page <audit> --open`. Not asked: say in one line that it can be opened. `stop-browser`, and say what was left running.
7. **Fix**, only when asked and with the code. One cause at a time, the cheapest with the largest effect first; load with `--baseline <page>-1`, three loads, `compare`. The number did not move: undo it and say so. React components go to `react-audit`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently), the rule, and why.

- **`WEB-AUDIT-01`** trap. A time is reported with its conditions: build, window size, processor and network limits, cache empty or full; a development server gives no time. Why: the same page takes several times longer with one of them changed, and two reports then compare nothing.
- **`WEB-AUDIT-02`** trap. A metric comes from three loads in the same conditions, as the middle one, with the smallest and the largest beside it. Why: one load moves by itself, and a gain smaller than that is noise.
- **`WEB-AUDIT-03`** trap. INP is reported only after real clicks and keys on the page; with none, it is "not measured", and blocking time is named as its substitute. Why: a load alone has no interaction, and a page that only looks fast passes.
- **`WEB-AUDIT-04`** decision. A lab number is never presented as what visitors get; that comes from real visits at the 75th percentile (`PERF-02`): the project's own monitoring, Search Console or PageSpeed Insights, which the person opens. Why: one machine, one network and one cache stand for nobody.
- **`WEB-AUDIT-05`** decision. A cause in code nobody opened is a hypothesis: the report names the element, the file and the function the browser gave, and what to look for there. Why: a guess written as a fact sends someone to the wrong place.
- **`WEB-AUDIT-06`** decision. Findings are ordered by effect on people: what stops someone from using the page, then the metrics that are poor, then those to improve; a finding with no effect on a metric or a person is left out. Why: a list of forty items is not acted on.
- **`WEB-AUDIT-07`** trap. A check of the widget is confirmed before it is reported as a fault: by Lighthouse, by the code, or by looking at the element. Why: the widget reads the page in a few milliseconds and cannot see everything around an element.
- **`WEB-AUDIT-08`** trap. A Lighthouse score of 100 is reported as "no automatic fault found", never as "accessible" (`A11Y-08`). Why: a clickable `<div>` that no keyboard reaches scored 100 in the test of this skill.
- **`WEB-AUDIT-09`** decision. On a site that is not local, the audit only looks: it opens, scrolls, types in a search and changes routes; it never submits, buys, deletes or signs up. Why: it is somebody's production.

## Report

In the person's language, at most 80 lines.

```text
web-audit: <pages>; <performance | accessibility | both>; <with the code | browser only>
Conditions: <build>; <window>; <limits>; <cache>; 3 loads
| Page | LCP | INP | CLS | FCP | TTFB | Blocking | Lighthouse a11y |
| --- | --- | --- | --- | --- | --- | --- | --- |
| <path> | <middle (smallest to largest), good / improve / poor> | ...
Fix first:
1. <what a person suffers> — <metric or rule ID, number> — <element, or file:line> — <change> — <expected effect, labeled as inference> — <web.dev link>
Then:      <the same, one line each>
By hand:   <keyboard, focus, 320 px: what was found, what was not checked>
Before and after: <the compare table>          # after a fix
Not known: <real visits, pages behind a login, screen reader, iframes>
Saved:     <path of result.json; the page, when it was made>
Running:   <nothing | what and why>
```

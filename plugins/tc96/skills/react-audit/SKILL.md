---
name: react-audit
description: 'Audits a whole React app in a real browser and improves its indicators: Core Web Vitals, accessibility, bundle and renders, with a live widget on the page that the person watches, and takes each bad number to the React cause (component, route, import, Effect) and its fix. Works with the code base, down to file:line, or with only the address, down to the component and script the browser shows. Use when a React, Next, Vite or TanStack app needs an audit or better indices: "audit our React app", "improve the Lighthouse and Web Vitals of the dashboard", "performance and accessibility audit of this React site, I have no code", "show the indicators while you audit", "audita a performance do app React", "melhorar os índices da aplicação". Not for every route of an app or its changes of route (router-audit), a page that is not React (web-audit), one slow interaction to trace (react-perf-hunter), a cause already measured (react-performance), a review of code or a diff without running it (react-review).'
version: 1.0.0
defines: [REACT-AUDIT]
rules:
  - WEB-AUDIT@^1
  - REACT-SLOW@^1
  - REACT-PERF@^1
  - REACT-BUNDLE@^1
  - REACT-BP@^1
  - REACT-PAT@^1
  - REACT-STATE@^1
  - REACT-EFFECT@^1
  - TSR-SPLIT@^1
  - PERF@^1
  - A11Y@^1
argument-hint: "<url or the app to run> | <routes> | <audit, or audit and fix> | <phone or desktop>"
allowed-tools:
  - "Bash(bash ${CLAUDE_SKILL_DIR}/../web-audit/scripts/audit.sh *)"
  - "Bash(bash ${CLAUDE_SKILL_DIR}/../react-perf-hunter/scripts/measure.sh *)"
---

# react-audit

The audit of [web-audit](../web-audit/SKILL.md), taken one level further: from the number to the React cause. Read that file first: its window, its steps, its `WEB-AUDIT-*` rules and its references hold here. This file says what React adds.

| Reference | Holds | Read at |
| --- | --- | --- |
| [references/causes.md](references/causes.md) | for each bad number: the React cause, how to see it with and without the code, the rule and the fix | step 4 |

## What there is to work with

| | With the code | Only the browser |
| --- | --- | --- |
| Build measured | production, served locally; development only to name components | what is published, which is production |
| Component names | from the development build, on the widget and in the report as `in <Name>` | short names, or none: the element and the script file |
| Bundle | the build's list of chunks | the `script` and `weight` lines |
| Ends at | `file:line` and a rule ID | what the browser shows, and what to search for in the code (`REACT-AUDIT-03`) |
| Fix | on request, step 6 | a list for who has the code |

## The audit window

`audit.sh` stands for `bash ${CLAUDE_SKILL_DIR}/../web-audit/scripts/audit.sh`. Add `--react` to `open` and `load`: the widget counts the commits per route, and the render probe is ready for a recording.

```sh
bash ${CLAUDE_SKILL_DIR}/../web-audit/scripts/audit.sh open http://localhost:4173/orders --react
```

What rendered in one action, and why: `measure.sh record 1 click <uid>`, in the same window (`bash ${CLAUDE_SKILL_DIR}/../react-perf-hunter/scripts/measure.sh`); its lines are in [reading.md](../react-perf-hunter/references/reading.md).

## Steps

1. **Know the app.** With the code: React version, compiler on or off, framework and rendering (browser only, server, built ahead), router and data library, build and preview commands. Without it: the `react` line of the report, and whether the HTML comes with content: `evaluate_script '() => fetch(location.href).then((answer) => answer.text()).then((html) => html.length + " " + /<h1/.test(html))' --pageId 1`.
2. **Measure**, steps 1 to 3 of `web-audit`, with `--react`. With the code: the production build. Routes: at most three, each opened directly and also reached by a link (`REACT-AUDIT-01`). Which route is slow is the question, or there are more than three: the skill `router-audit`.
3. **Accessibility**, step 4 of `web-audit`, with § 4 of its reference on every change of route.
4. **From the number to the cause.** The metric that is worst first, then its row in [causes.md](references/causes.md). With the code, load the development build once to get the component's name, then open its file. For an interaction over 200 ms, use the skill `react-perf-hunter`, in trace mode: it names and proves the line.
5. **Order, save and report**, step 6 of `web-audit`: the same `result.json` and page, and its report with the lines below.
6. **Fix**, only when asked. One cause at a time, in the order of the report:

   | Cause in | Skill that fixes it |
   | --- | --- |
   | render, memoization, bundle, lazy | `react-performance` |
   | state, Effect, context, markup and accessibility of a component | `react` |
   | form | `react-form` |
   | route split, preload, title of the route | `tanstack-router` |
   | request repeated or in a chain | `tanstack-query` |

   Then the same build, three loads with `--baseline <name>`, and `compare`. The metric did not move: undo, and go back to step 4 (`REACT-AUDIT-04`).

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently), the rule, and why.

- **`REACT-AUDIT-01`** trap. A route is measured both ways: opened directly, for LCP, and reached inside the app with `go`, for the time to its content, the interaction, the shifts and the commits of its `route` line. Why: the LCP belongs to the address that was loaded, so a slow second screen looks like a good page.
- **`REACT-AUDIT-02`** trap. Times come from a production build; a development build only gives names and counts (`REACT-SLOW-03`). Why: development React does extra work, and its files are not the ones people download.
- **`REACT-AUDIT-03`** decision. Without the code, the report says what to search for (the text on the element, the class, the name of the chunk, the shape of the component) and calls the React cause a hypothesis. Why: a minified name proves which script ran, not which line is wrong.
- **`REACT-AUDIT-04`** decision. A fix counts when the metric that opened the finding moved beyond the spread of the three loads; fewer renders alone are not an improvement of the indicator. Why: a cheap render removed changes nothing for a person (`REACT-SLOW-07`).
- **`REACT-AUDIT-05`** decision. Memoization is never the first proposal for LCP, FCP or CLS. Why: those come from what is downloaded and when it is drawn, and `memo` changes neither.

## Report

The report of `web-audit`, first line `react-audit: ...`, with these lines after the table:

```text
React:     <version>, compiler <on | off | unknown>; <browser only | server | built ahead>; measured on <production | what is published>
Routes:    <path> — content after <ms>, slowest interaction <ms>, CLS <n>, commits <n>
Bundle:    <kB of script on the first route>; <largest chunks, or largest script files>
```

Each finding names the component and the rule: `<Component> — file:line — <ID>`, or `hypothesis: <what to search for>`.

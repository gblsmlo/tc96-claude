---
name: router-audit
description: 'Audits the routes of a running React app: lists every route the router knows, measures each change of route from the click to the main content, splits it into guard, loader, code and drawing, checks direct opening, preload, back, title and focus, and says which routes are slow and why. Made for TanStack Router, in production and without the code; with the code it ends at file:line. Other routers are measured, not explained. Use when the question is about routes or navigation as a whole: "audit the routes of our app", "which pages are slow to open", "navigation between screens feels slow", "is code splitting working per route", "does preload help", "router audit of https://...", "audita as rotas", "quais telas demoram para abrir". Not for a whole audit of a page (web-audit, react-audit), one slow click that changes no route (react-perf-hunter), a review of route code without running it (tanstack-review), writing or fixing routes (tanstack-router).'
version: 1.0.0
defines: [ROUTER-AUDIT]
rules:
  - WEB-AUDIT@^1
  - REACT-AUDIT@^1
  - TSR-LOAD@^1
  - TSR-NAV@^1
  - TSR-SPLIT@^1
  - TSR-SEARCH@^1
  - A11Y@^1
argument-hint: "<url or the app to run> | <routes, or all> | <audit, or audit and fix>"
allowed-tools:
  - "Bash(bash ${CLAUDE_SKILL_DIR}/../web-audit/scripts/audit.sh *)"
---

# router-audit

Which route is slow, opened directly or reached by a link, and what holds it. It works in the window of [web-audit](../web-audit/SKILL.md): read that file first; its steps for the window, its `WEB-AUDIT-*` rules and its saved audit hold here.

| Reference | Holds | Read at |
| --- | --- | --- |
| [references/routes.md](references/routes.md) | how to read a change of route; for each reading, the cause with and without the code, the rule and the fix; the checks by hand | steps 3 to 5 |

## What there is to work with

| | With the code | Only the browser |
| --- | --- | --- |
| Map of routes | `routes 1`, and the file of each one in `routeTree.gen.ts` | `routes 1`: TanStack Router gives the whole list, with the routes no link shows |
| Steps of a change | the same as without it | guard, loader and code timed by route |
| Split | the chunk of each route in the build, and the import that holds it | whether the route is split, and what it downloads |
| Ends at | `file:line` and a `TSR-*` ID | the route, the step and the request; the cause in the code is a hypothesis (`WEB-AUDIT-05`) |

`routes 1` says `none found`, or a router that does not list its routes: the map comes from the links of the page, `go` still measures the ones it can click, and the steps are missing. Say so in the report.

## The commands

`audit.sh` stands for `bash ${CLAUDE_SKILL_DIR}/../web-audit/scripts/audit.sh`.

| Need | Command |
| --- | --- |
| open, with the widget before the router starts | `open <url> --react` |
| every route and what it has | `routes 1` |
| change to a route and print what it took | `go 1 <path>` |
| the same change three times with nothing in the cache, saved as `<name>-1` to `-3` | `repeat 1 <from-url> <path> <name>` |
| the route opened directly | `load 1 <url> --react`, then `report 1` |
| save the pass | `report 1 <app>-pass` |

## Steps

1. **Know the app.** With the code: router and version, `createRouter` options, router plugin options, `routeTree.gen.ts`, the production build. Without it: `routes 1`. The page asks for a sign-in: the person signs in, in the window.
2. **Choose the routes** (`ROUTER-AUDIT-02`). From the map, leave out layouts, redirects, sign-in and error routes, and the ones that create, edit or connect something on a site that is not local (`WEB-AUDIT-09`). A route with a `$param` needs a real address: take it from a link of its list (`ROUTER-AUDIT-05`). Tell the person which ones stay out.
3. **Quick pass.** From the first page, `step 1 "<what is being audited>"` and `go 1 <path>` for each route, up to 15, in the order a person would follow. Then `report 1 <app>-pass`. Read each change with [routes.md](references/routes.md) § 1.
4. **Measure the three worst.** For each, `repeat 1 <url of the page before it> <path> <app>-<route>`: three times, with nothing in the cache (`ROUTER-AUDIT-03`), some 40 s in all. A `content` not measured in one of them: say how many were. Then open each one directly, for its LCP. The value is the middle of the three (`WEB-AUDIT-02`).
5. **Check by hand**, on two or three routes, § 3 of the reference: preload, back and forward, reload, a bad search value, an address that does not exist, keyboard.
6. **From the reading to the cause**, § 2 of the reference. With the code, open the file of the route and quote the line.
7. **Order, save and report**, step 6 of `web-audit`: `result <app>-routes`, with three loads of the first page in `loads`, the pass in `use` and the repeats in `changes`. The page gets one bar per route.
8. **Fix**, only when asked, with `tanstack-router`; a request with `tanstack-query`; a slow render with `react-performance`. Then step 4 again for that route, and `compare`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently), the rule, and why.

- **`ROUTER-AUDIT-01`** trap. The time of a change is `content`, from the click to the largest paint it caused, or the end of the `loading marks` when that is later; never `first paint`, and `router done` only when there was no click, named as such. Why: the first paint is often the menu that marks the new item, some 20 ms after the click, while the content is still loading.
- **`ROUTER-AUDIT-02`** decision. First every kind of route once, one address per pattern, at most 15; then only the three worst are repeated. Why: the slow route is rarely the one people suspect, and repeating all of them takes an hour.
- **`ROUTER-AUDIT-03`** trap. A repeat begins with `reload`. Why: on the second visit the code and often the data are already there, so the route looks fast.
- **`ROUTER-AUDIT-04`** trap. A click of the script has no time to preload; the report says so, and the gain of preload is measured apart, with `hover` one second before. Why: a person rests on the link before the click, so the plain number is the worst case, not the usual one.
- **`ROUTER-AUDIT-05`** decision. The value of a `$param` comes from a link of the app, never guessed. Why: an invented one measures the error screen, or asks for something of another person.

## Report

The report of `web-audit`, first line `router-audit: ...`, with these lines in place of its table:

```text
Router:   <name>; <n> pages, <n> with their own code; preload <intent | viewport | render | off>
Measured: <n> routes of <n>; left out: <which, and why>

| Route | Content | Guard | Data | Code | In a row | Opened directly (LCP) |
| --- | --- | --- | --- | --- | --- | --- |

Preload:  <route> — <ms> with no hover, <ms> after one second on the link
By hand:  back <ok | what was lost>; reload <...>; bad search <...>; not found <...>; title and focus <...>
```

Each finding names the route and the step: `/orders, guard — file:line — <ID>`, or `hypothesis: <what to search for>`.

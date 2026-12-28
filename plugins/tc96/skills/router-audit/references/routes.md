---
description: How to read a change of route measured by the audit widget, the cause and the fix of each slow step in TanStack Router with and without the code, and what to check by hand.
---

# Reading the routes

## Contents

1. The lines of a change
2. From the reading to the cause and the fix
3. Checks by hand
4. What this measurement cannot say

## 1. The lines of a change

| Line | Reads |
| --- | --- |
| `content` | from the click to the largest paint that click caused: what a person waits. Chrome calls it the LCP of a soft navigation; this audit uses the limits of the LCP, 2.5 s and 4 s |
| `first paint` | the first thing the click changed, often only the menu |
| `router done` | when the router had guard, loader and code; the content can come later, from a query inside the component |
| `loading marks` | how long a skeleton or a busy mark stayed on the screen, read every 0.1 s. When it is later than `content`, the person waits until then: `content` is only the frame of the page |
| `step: <route> beforeLoad` | the guard. Guards run one after the other, from the root down, before any loader |
| `step: <route> loader` | the data of the route. Loaders of one change run together; one longer than `content` is a refresh behind data already shown |
| `step: <route> code` | the download of the code of the route |
| `preloaded` | steps that began before the click |
| `code`, `requests`, `in a row` | files and data asked during the change; `in a row` is the longest line where each request begins just after another ends: a lead, not a proof |
| `after` | title, focus and scroll of the window once the page is quiet |

A short example: guard 0 to 200, loader 200 to 600, content 612. The loader waited for the guard; nothing else held the page.

## 2. From the reading to the cause and the fix

| Reading | Without the code, say | With the code, look at | Rule and fix |
| --- | --- | --- | --- |
| a guard over 100 ms | which route, and the request made during it | `beforeLoad` that awaits a fetch | `TSR-LOAD-05`: data to the `loader`; the session read once and kept in the context |
| the same guard slow on every change | it asks again each time | a session or permission fetched with no cache | a cached read, `TSR-LOAD-16` |
| `loader` long, one request | the request and its time | the endpoint | the server; or show the page first, with `pendingComponent` or a deferred part |
| `loader` long, requests in a row | the order of the requests | `await` after `await` | `Promise.all`, `REACT-BP-07` |
| `router done` early, `content` late | the requests that begin after it | a query only the component asks for | `TSR-LOAD-15`, `TSR-LOAD-16`: the loader warms it |
| `code` long | files and kB of the route | an editor, a chart or a table imported by the route | `REACT-BUNDLE-05`: load it where it is used |
| `code` begins after `loader` | the order of the steps | a loader split in its own file | `TSR-SPLIT-06` |
| `router-split`: routes in the main script | which ones | `autoCodeSplitting` off, a route file that exports its component, a static import of the page elsewhere | `TSR-SPLIT-08`, `REACT-BUNDLE-04` |
| `requests` in the tens, most to one address with a different ID | the address and how many; the count grows with the data | a query inside a list item or a `useQueries` over a list | one request for the whole list, or only for what is on the screen; `REACT-BP-07` |
| no step over 100 ms, `content` late | long tasks and the `script` lines | a heavy render | the skill `react-perf-hunter` |
| `router-preload`: off | `defaultPreload` is off | `createRouter` | `defaultPreload: 'intent'` |
| `router-preload-stale` | the option is not 0 and the context has a Query client | `createRouter` | `TSR-LOAD-14` |
| two rows for one click | the first route sends to the second | a redirect in `beforeLoad` | a link straight to the destination |

A redirect, a loader error and an aborted change also end a step: open the route before calling it slow.

## 3. Checks by hand

| Check | How | Fault |
| --- | --- | --- |
| Preload | `hover 1 <uid>`, one second, `go 1 <path>`; against the same `go` after a `reload` | no `preloaded` line, or the same `content` |
| Back and forward | scroll the list, open an item, `navigate_page 1 --type back` | the place, the filter or the page of the list is lost (`TSR-NAV-19`, `TSR-SEARCH-01`) |
| Reload | on a filtered page, `reload 1 --react` | the filter or the tab is lost (`TSR-SEARCH-01`) |
| Bad search value | open the page with `?page=abc` | an error screen in place of the default (`TSR-SEARCH-03`) |
| Not found | an address that does not exist, at the root and below a layout | a blank page, or no way back |
| Title and focus | the `after` line; then Tab once | the same title (`TSR-NAV-20`); focus on the page (`A11Y-15`) |
| New tab | the item of the menu is an `a` with an address | a button that navigates (`TSR-NAV-02`) |

## 4. What this measurement cannot say

- The list of routes comes from `window.__TSR_ROUTER__`, which TanStack Router sets and does not document: a later version can take it away. Checked in `@tanstack/router-core` 1.168, 1.171 and 1.172.
- With no click there is no `content`: a route no link shows has only `router done`. The browser can also lose the click behind a late paint, or see nothing larger than what the click drew first; the widget then says `not measured`, never the time of the menu.
- The menu is what is in a `nav`, an `aside`, a tree, the header of the page, or outside `main` when the page has one. On a page with none of these marks the widget cannot tell: read what `content` names, and repeat when it is an item of the menu.
- A skeleton is known by `aria-busy`, `role=progressbar` with no value, or the word skeleton or `animate-pulse` in its class. A page that marks its wait another way has no `loading marks` line.
- `search` says the route validates its search, not that it does it well.
- Content drawn long after, by a timer or a socket, can be left out of the click that caused it.
- A route that is quick here can be slow with more data: say how many rows it had.

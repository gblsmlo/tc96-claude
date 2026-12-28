---
description: For each bad number of an audit, the React cause to check, how it shows with the code and in the browser alone, the rule that names it and the fix.
---

# From the number to the React cause

## Contents

1. LCP and FCP
2. INP and blocking time
3. CLS
4. Accessibility
5. What is not React

## 1. LCP and FCP

| Cause | In the browser alone | In the code | Rule, fix |
| --- | --- | --- | --- |
| the page is empty until JavaScript runs | the HTML has no `h1`; `render delay` is the largest part of the LCP | `createRoot` on an empty `div`, no server render | send HTML from the server or built ahead, at least for the first routes ([optimize-lcp](https://web.dev/articles/optimize-lcp)); a decision of the project, ask |
| everything comes in one file | one large script; `Blocking` high at the load | routes imported at the top of the router; editors and charts imported statically | `TSR-SPLIT-*`, `REACT-BUNDLE-04`, `REACT-BUNDLE-05` |
| a library comes whole | a large vendor file | an import from the root of the package | `REACT-BUNDLE-09` |
| requests wait for each other | requests start one after another in `list_network_requests 1` | `await` after `await`; a child that fetches after its parent | `REACT-BP-07`, `REACT-EFFECT-06`, `PERF-05` |
| the screen waits for the slowest data | a spinner, then everything at once | one `await` or one Suspense over the page | `REACT-BUNDLE-01`, `REACT-BUNDLE-02` |
| the main image is found late | `load delay` large; `lcp-lazy`, `lcp-priority` | an image component that is lazy by default; the image drawn after a request | no `lazy`, `fetchPriority="high"` on that one |
| third parties first | other hosts among the first requests, `render-blocking` | scripts in the HTML head, or started before `render` | `REACT-BUNDLE-06` |

## 2. INP and blocking time

| Cause | In the browser alone | In the code | Rule, fix |
| --- | --- | --- | --- |
| one state renders half the page | the click makes one long frame; `to paint` or `handlers` large | state above who uses it | `REACT-PAT-02`, then `REACT-PERF-01` |
| thousands of rows | `dom-size`, with the element of many children | a `.map` with no limit | `REACT-PERF-09` |
| typing waits for a list | INP on a field, event `keydown` | filter in the same update as the field | `REACT-PERF-10` |
| a change of tab or route waits for its render | INP on a link or a tab | an urgent update with heavy content | `REACT-PERF-06`, `REACT-BUNDLE-08` |
| context with a new value each time | many commits per click | `value={{ ... }}` | `REACT-STATE-07`, `REACT-STATE-08` |
| the page works while nobody touches it | `react-idle` | timer, store or socket read in render | `REACT-BP-01`, `REACT-BP-20` |
| state copied by an Effect | two commits or more per click | `useEffect` that calls `setState` from props | `REACT-PAT-01` |
| slower with use | INP grows from one `report` to the next | an Effect with no cleanup | `REACT-EFFECT-01` |

With the code, `react-perf-hunter` proves which of these it is; the browser alone gives a hypothesis.

## 3. CLS

| Cause | In the browser alone | In the code | Fix |
| --- | --- | --- | --- |
| the skeleton is not the size of the content | the shift is on what comes after a list or a card | a fallback of another height | the same size in both |
| content that comes in above | the shift is on the whole page | a banner or a notice drawn after an Effect or a request | reserve the place, or draw it over the page |
| the first draw is wrong | a shift right after the load, a hydration error in the console | the size of the window or `localStorage` read in an Effect | CSS media queries; the value known by the server |
| images | `img-size` | an image component with no size | `width` and `height` |
| the answer takes over 500 ms | a shift with no click just before, in a `route` line | new content after a slow request | a placeholder at once |

## 4. Accessibility

| Cause | In the browser alone | In the code | Rule |
| --- | --- | --- | --- |
| a clickable `div` | `click-no-key` | `onClick` on a `div` or `span` | `A11Y-01` |
| an icon button with no name | `control-name`, many times in the same component | the component does not require a label | `A11Y-03`; make the prop required |
| a field with no label | `field-label` | the field component does not tie `id` and `htmlFor`; use `useId` | `A11Y-06` |
| the route changes in silence | same title, focus on `body` | no title and no focus in the router | `A11Y-02`, `A11Y-15` |
| a message nobody hears | the region appears together with its text | `{error && <p role="alert">}` drawn with its region | keep the region on the page, change the text |
| a dialog that loses the focus | Escape does nothing; focus on `body` after it closes | a hand-made dialog | `A11Y-13`; `<dialog>` or the project's own |

A fault in a component of the UI kit is one finding with the number of places: fixed once, it leaves all the pages.

## 5. What is not React

`TTFB`, redirects, compression, cache, image format and hosts belong to the server and the build. They are often the largest part and the cheapest to fix: [performance.md](../../web-audit/references/performance.md) § 3.

---
description: What each number of the audit widget means and where its limit comes from, the cause and the fix each reading points to, the performance checks by name, and what the widget cannot see.
---

# Performance: from the number to the fix

## Contents

1. The numbers
2. The lines of the report
3. From the reading to the cause and the fix
4. The checks by name
5. What it does not see

## 1. The numbers

| Number | Says | Good | Poor | Source |
| --- | --- | --- | --- | --- |
| LCP | when the largest text or image was on the screen | ≤ 2.5 s | > 4 s | [lcp](https://web.dev/articles/lcp) |
| INP | how long the slowest click, tap or key took to show something; one in fifty is left out | ≤ 200 ms | > 500 ms | [inp](https://web.dev/articles/inp) |
| CLS | how much the page moved by itself, in its worst burst | ≤ 0.1 | > 0.25 | [cls](https://web.dev/articles/cls) |
| FCP | when anything was on the screen | ≤ 1.8 s | > 3 s | [fcp](https://web.dev/articles/fcp) |
| TTFB | when the first byte arrived | ≤ 0.8 s | > 1.8 s | [ttfb](https://web.dev/articles/ttfb) |
| Blocking | time over 50 ms of each long task, from FCP to 5 s after the load or the first interaction | ≤ 200 ms | no limit given | [tbt](https://web.dev/articles/tbt) |

LCP, INP and CLS are the Core Web Vitals; the others explain them. The limits
are for the 75th percentile of real visits, phone and desktop apart
([vitals](https://web.dev/articles/vitals)). "Blocking" is close to the Total
Blocking Time of Lighthouse, not equal: Lighthouse ends it at another moment.

## 2. The lines of the report

| Line | Reads |
| --- | --- |
| `LCP parts` | the four parts that add up to the LCP, with the share web.dev gives as a guide |
| `INP` | `wait`: the page was busy; `handlers`: the code of the event; `to paint`: style, layout and paint |
| `shift` | the largest movements, with what moved, not what pushed it |
| `script` | time per file and function in frames over 50 ms; `forced layout` is time spent measuring the page after changing it |
| `weight` | requests and kilobytes; `hide their size` counts files of other hosts that do not tell |
| `route` | the same per route of a single page app; `change` gives the time from the click to the main content, in Chrome 151 or later ([soft navigations](https://developer.chrome.com/docs/web-platform/soft-navigations-experiment)); the steps are read in [routes.md](../../router-audit/references/routes.md) |
| `fail`, `look` | a fault, and a lead to check |
| `limit` | what this report cannot say |

## 3. From the reading to the cause and the fix

**LCP**: work on the part furthest over its guide ([optimize-lcp](https://web.dev/articles/optimize-lcp)).

| Part (guide) | Usual cause | Fix |
| --- | --- | --- |
| TTFB (40%) | redirect, no cache at the edge, slow server | drop the redirect; cache the HTML; stream it ([optimize-ttfb](https://web.dev/articles/optimize-ttfb)) |
| load delay (10%) | the image is lazy, is a CSS background, or is added by JavaScript | `src` in the HTML, no `loading="lazy"`, `fetchpriority="high"`, or a preload |
| load time (40%) | a heavy image, another host | the size shown, AVIF or WebP, same host or `preconnect` |
| render delay (10%) | CSS and scripts in the way, a page drawn only by JavaScript | `defer`, less CSS, HTML from the server or built ahead |

With text as the LCP there is no file: the two load parts are 0, and a slow one is render delay.

**INP**: the largest of the three ([optimize-inp](https://web.dev/articles/optimize-inp)).

| Part | Cause | Fix |
| --- | --- | --- |
| wait | a long task was running: the load, a timer, a third party | split the task, load less at first |
| handlers | too much work in the event | show the answer first, leave the rest for after the paint (`scheduler.yield`, `setTimeout`) ([optimize-long-tasks](https://web.dev/articles/optimize-long-tasks)) |
| to paint | many elements, forced layout | fewer elements, `content-visibility`, read sizes before writing styles ([dom-size-and-interactivity](https://web.dev/articles/dom-size-and-interactivity)) |

**CLS**: what pushed the element that moved ([optimize-cls](https://web.dev/articles/optimize-cls)): an image or an embed with no size, content put above, a font that changes the text, an animation of `top` or `height`. Fix: `width` and `height` or `aspect-ratio`, a placeholder of the same size, a fallback font of the same measures, `transform`. A shift within 500 ms of a click does not count; a request that answers later than that does.

**Blocking**: the files of the `script` lines. Remove, split with `import()`, load after the first paint; a third party with no owner goes first.

**Weight**: no limit on web.dev is quoted here. Compare with the project's budget (`PERF-03`), and look for code the page does not use in DevTools, Coverage.

For more on a load, `performance_start_trace 1 --reload --autoStop` gives the insights of Chrome, unused code and the request chain included; the reload has no widget.

## 4. The checks by name

| Check | Found when | Topic |
| --- | --- | --- |
| `lcp-lazy` | the LCP image has `loading="lazy"` | LCP |
| `lcp-priority` | slow LCP, image with no `fetchpriority="high"` | LCP |
| `lcp-part` | slow LCP: the part furthest over its guide | LCP |
| `render-blocking` | files the browser marks as blocking the first paint | FCP |
| `redirect` | the address answered with a redirect of the same site | TTFB |
| `not-compressed` | text over 4 kB with the same size packed and unpacked; not checked on a local address | LCP |
| `img-size` | no `width` and `height`, no `aspect-ratio`; harmless when CSS fixes the height | CLS |
| `img-heavy` | more than 4 times the pixels shown | LCP |
| `img-below` | two screens below, and not lazy | LCP |
| `font-display` | `auto` or `block` | LCP |
| `layout-animation` | an animation of size or position | CLS |
| `dom-size` | over 800 elements to look at, over 1,400 to fix; the element with the most children | INP |

## 5. What it does not see

- Iframes: their shifts and interactions count for real visits, not here.
- A page restored by the back button, which counts for real visits
  ([bfcache](https://web.dev/articles/bfcache)).
- LCP and FCP of a tab that loaded in the background.
- Put in a page already loaded, the widget reads the load from the browser's
  records, but interactions under 104 ms and React commits before it are lost.
- Its own clicks, tasks and paint are left out; a `<dialog>` open as modal
  makes the panel wait until it closes.
- The window opened for a site lets the page load files from any address
  (`BROWSE-01`): without that, blocked fonts and images would fake the numbers.

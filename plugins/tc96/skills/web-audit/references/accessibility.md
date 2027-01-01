---
description: What the audit widget, Lighthouse and only a person can find in accessibility, the checks by name with the rule each one proves, the pass by hand with keyboard and narrow window, and how a fault is written.
---

# Accessibility: three readers

## Contents

1. Who finds what
2. The checks by name
3. The pass by hand
4. Single page apps
5. How a fault is written

## 1. Who finds what

web.dev orders an audit as automatic, by hand, assistive technology
([test-automated](https://web.dev/learn/accessibility/test-automated),
[test-manual](https://web.dev/learn/accessibility/test-manual),
[test-assistive-technology](https://web.dev/learn/accessibility/test-assistive-technology)).

| Reader | Finds | Does not find |
| --- | --- | --- |
| the widget, live | the checks of § 2, on what is on the screen now | the full set of ARIA rules, shadow DOM, iframes |
| Lighthouse, `a11y` | the rules of axe with a weight ([scoring](https://developer.chrome.com/docs/lighthouse/accessibility/scoring)) | focus that cannot be seen, small targets, motion, announcements |
| by hand, § 3 | order, traps, focus, sense | what a screen reader says |
| a person with a screen reader | whether the page can be used that way | |

The last row is never done here: it goes to `Not known`.

## 2. The checks by name

| Check | Found when | Rule |
| --- | --- | --- |
| `page-lang`, `page-title`, `page-main`, `page-h1` | no `lang`; no title; not one `main`; not one `h1` | `A11Y-15` |
| `heading-skip` | an `h3` right after an `h1` | `A11Y-15` |
| `img-alt`, `iframe-title`, `control-name` | nothing for a screen reader to say | `A11Y-03` |
| `field-label` | no label; a placeholder is not one | `A11Y-06` |
| `tab-order` | `tabindex` above 0 | `A11Y-02` |
| `hidden-focus` | Tab reaches something under `aria-hidden` | `A11Y-02` |
| `click-no-key` | React: `onClick` on an element no keyboard reaches | `A11Y-01` |
| `small-target` | under 24 px and close to another; web.dev asks for about 48 px on touch ([tap targets](https://web.dev/articles/accessible-tap-targets)) | `A11Y-12` |
| `contrast` | under 4.5:1, or 3:1 for text of 24 px, or 18.66 px in bold | `A11Y-04` |
| `contrast-unsure` | text over an image, a gradient or a transparency | `A11Y-04` |
| `zoom-blocked` | the viewport forbids zoom | WCAG 1.4.4 |
| `side-scroll` | the page is wider than the window | `A11Y-14` |
| `captions` | a video with no captions track; they may be in the picture | WCAG 1.2.2 |
| `endless-motion` | an animation with no end: look for a way to stop it and for `prefers-reduced-motion` | `A11Y-07` |

Lighthouse and the widget disagree: Lighthouse decides on what both read; open the element to say why.

## 3. The pass by hand

In the audit window, `press_key` and a screenshot after each doubt:

1. **Tab** from the top to the end: the order follows the page, each stop can be seen, nothing is skipped, nothing holds the focus (`A11Y-02`).
2. **Enter and Space** on each control of the path; arrows inside tabs, menus and lists (`A11Y-13`).
3. **Dialog and menu**: the focus goes in, Escape closes, the focus returns to what opened it.
4. **Form**: send it empty, only on a local page; the error is in text, tied to its field, and the focus or an announcement leads to it (`A11Y-06`).
5. **320 px**: `emulate 1 --viewport 320x800x2`, no `mobile`; nothing is cut and nothing scrolls to the side (`A11Y-14`). Remove the widget first, from its own button.
6. **Color**: a state shown by color alone (`A11Y-05`).
7. **Words**: titles, links and `alt` say what they are; "click here" does not.

## 4. Single page apps

A change of route is not a load, so what the browser did alone is the app's work
([javascript](https://web.dev/learn/accessibility/javascript)):

- the title changes with the route;
- the focus goes somewhere chosen: the `h1`, the main region or a skip link;
- a message region is on the page from the start, and only its text changes.

Check: change route with the keyboard, then `evaluate_script '() => [document.title, document.activeElement.outerHTML.slice(0, 200), document.querySelectorAll("[aria-live], [role=status], [role=alert]").length]' --pageId 1`. A focus left on `body` is the fault.

## 5. How a fault is written

Who is stopped, from doing what, where, and the change: "With a keyboard nobody opens the cart: `div.cart` answers only to a click. Make it a `<button>` (`A11Y-01`)." One fault for one component, with the number of places, not one line per place.

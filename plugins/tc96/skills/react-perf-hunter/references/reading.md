---
description: The commands of measure.sh, what each line of a measurement means, the cause each reading points to with the rule that names it, and the limits of the probe.
---

# Reading a measurement

## Contents

1. Commands
2. The lines
3. From the reading to the cause
4. Limits

## 1. Commands

`measure.sh` stands for `bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh`; `<p>` is
the page number `open` prints.

| Do | Command |
| --- | --- |
| start and stop the browser | `measure.sh start-browser`, `measure.sh stop-browser` |
| open a page with the probe | `measure.sh open <url>` |
| record a load | `measure.sh load <p> <url>` |
| record one action | `measure.sh record <p> click <uid>`, `measure.sh record <p> type_text '<text>'` |
| record the page left alone | `measure.sh record <p> wait 5` |
| record several actions together | `measure.sh start <p>`, the actions, `measure.sh stop <p>` |
| find an element | `measure.sh take_snapshot <p>` |
| click, type, press a key | `measure.sh click <p> <uid>`, `measure.sh type_text <p> '<text>'`, `measure.sh press_key <p> Backspace` |
| slow the processor, like a phone | `measure.sh emulate <p> --cpuThrottlingRate 4` |

- Focus a field with a click before recording, so the click is not recorded.
- Type with `type_text`, one key at a time as a person does; `fill` sets the
  whole value in one change.
- Other commands are those of `browser-inspector`; its limits hold here:
  local addresses only, one browser at a time.
- After a reload that `measure.sh` did not make, the probe is gone: `reload <p> <url>`.

## 2. The lines

| Line | Reads |
| --- | --- |
| `commits` | how many times React changed the page; one per key or click is normal |
| `render time` | the sum of `self ms`; not in a production build |
| `interactions` | the slowest events, from the input to the next paint: `wait` for the page to be free, `handlers`, `to paint` (render, layout and paint) |
| `long tasks` | each block of 50 ms or more in which the page answers nothing |
| `page` | nodes, active `setInterval`, and listeners on `window` and `document`, before and after |
| `started by` | the components whose state changed: where the commit began |
| `renders` | renders after the first; `mounts` are first renders |
| `avoidable` | renders in which nothing changed, or only the identity of a prop or context |
| `why` | the two most common reasons, with their count |

`new identity, same content` compares data by its JSON and a function by its
source text. A function can have the same text and still close over another
value: read the code before calling it needless.

## 3. From the reading to the cause

| Reading | Cause to check | Rule |
| --- | --- | --- |
| many children: `parent rendered, nothing changed` | state sits above what uses it; then a missing `memo` | `REACT-PAT-02`, `REACT-PERF-01` |
| `prop onX (new identity, same content)` | a function or object made in render, passed to a `memo` component | `REACT-PERF-03` |
| `prop items (new identity, same content)` with an empty value | a `?? []` or a default literal | `REACT-BP-03` |
| `context (new identity, same content)` | a provider whose `value` is built in render | `REACT-STATE-07` |
| `context` really changed, most readers do not use the part that changed | one context for values that change at different times | `REACT-STATE-08` |
| few components, one with most of `self ms` | a computation in render | `REACT-PERF-01`, then `useMemo` |
| thousands of rows, each fast; long `to paint` | too many nodes on the page | `REACT-PERF-09` |
| many `mounts` of a component that was on screen | a component declared inside another, or a `key` that changes | `REACT-BP-19`, `REACT-PAT-11` |
| more than one commit per event | state set in an Effect from other state | `REACT-PAT-01` |
| commits with no interaction | a timer, or a subscription to a value that changes all the time | `REACT-BP-01`, `REACT-BP-20` |
| `listeners` or `intervals` grow at each repetition | an Effect with no cleanup | `REACT-EFFECT-01` |
| the field waits for the list while typing | the slow part is not deferred | `REACT-PERF-10` |
| long `handlers` | the work is in the event handler, not in the render | none |
| long `wait` | another task was running: look at the one before | none |
| long `to paint`, small `render time` | layout and paint: many nodes, or styles | `REACT-PERF-09`, `REACT-BP-23` |
| a slow load with one long task | the first render, or the size of the code | `REACT-PERF-09`, `REACT-BUNDLE-04` |

Two causes at once are common: a `memo` broken by a function prop and by a
context at the same time. Removing one changes no count, so the `why` column is
read whole.

## 4. Limits

- Checked on React 19.3 with Vite in development and in production.
- A production build has no `render time`, and its names are shortened or
  `Anonymous`: find the component in development, time it in production.
- Development mounts Effects twice under `<StrictMode>`: a leak of one listener
  shows as two.
- Listeners on other elements, `setTimeout`, workers and memory are not counted.
- The probe takes some time of its own, given in the last line; when it is more
  than a tenth of the interaction, the time of the interaction is not used.
- An interaction under 16 ms is not listed.

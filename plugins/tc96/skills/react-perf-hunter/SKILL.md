---
name: react-perf-hunter
description: 'Finds why a React screen is slow by measuring it running: drives the interaction in a real browser, counts what each component rendered and why (state, context, a prop with a new identity, a parent), times the interaction and the long tasks, sees leaked listeners and timers, and names the component and line that cause it. Looks for unknown performance bugs in one screen, or fixes one and measures again. Use when someone says a React page or component is slow, heavy or stuck and wants to know why, or asks for performance bugs: "typing in the search lags, why", "clicking a row freezes the screen", "this page gets slower the longer it stays open", "find performance problems in the dashboard", "a tela está lenta", "what is re-rendering here". A question changes no file. Not for the audit of a whole app (react-audit), a cause already measured (react-performance), reviewing code without running it (react-review), only a page metric (browser-inspector) or a slow server or query (bug-hunter).'
version: 1.1.1
defines: [REACT-SLOW]
rules:
  - PERF@^1
  - BROWSE@^1
  - EVID@^1
  - REACT-PERF@^1
  - REACT-BUNDLE@^1
  - REACT-BP@^1
  - REACT-STATE@^1
  - REACT-EFFECT@^1
  - REACT-PAT@^1
  - TEST@^1
allowed-tools:
  - "Bash(bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh *)"
  - "Bash(bash ${CLAUDE_SKILL_DIR}/../claim-challenger/scripts/evidence.sh *)"
---

# react-perf-hunter

Turn "it is slow" into a number, a component and a line.

| Asked to | Mode | Changes files | Steps |
| --- | --- | --- | --- |
| "why is X slow", "what re-renders here" | trace | no | 1 to 7 |
| "make X fast", "fix the lag" | fix | yes | 1 to 4, then 8 |
| "find performance problems in X" | hunt | no | 9 |

In every mode, a cause reaches the report with an evidence folder (steps 3 and 5) and the verdict of a judge (step 6), also when it is plain from the code (`REACT-SLOW-08`).

## References

| File | Holds | Read at |
| --- | --- | --- |
| [references/reading.md](references/reading.md) | the commands, every line of the measurement, and the cause each reading points to | step 3 |
| [react-performance](../react-performance/SKILL.md) | the rule lines a cause is named with, and the fix | steps 4 and 8 |
| [Evidence](../../docs/foundations/evidence.md) §§ 2 and 3 | what counts as proof, what is kept, who judges (`EVID-*`) | step 3 |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| `react` below 19, or no React on the page | Say so; stop. The probe was checked on React 19.3. |
| The app does not run here, or Chrome is missing | `react-review`, saying that nothing was measured. |
| React is a small part of the time (`REACT-SLOW-05`) | Name where the time goes; the server or a query goes to `bug-hunter`, refetching to `tanstack-review`. |
| The measured interaction is fast | Report the numbers and ask for the data or the device it is slow on. No cause. |
| A slow download, a large bundle, no slow interaction | `react-performance`, with the load measurement. |

## Steps

1. **Name the scenario.** One screen, one interaction, how much data, what counts as slow. The targets are in [Performance](../../docs/foundations/performance.md) § 1: 200 ms for an interaction, 2.5 s for the largest paint. Keep `git status --short`. Read the React version and whether the compiler is on.
2. **Have the app running.** Reuse the server that answers, else start the dev command in the background and stop it at the end. Check that the screen has data like the real one (`REACT-SLOW-02`).
3. **Measure**, with `bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh`, one call per command, as in [reading.md](references/reading.md):
   1. `start-browser`, `open <url>`, `take_snapshot <page>`;
   2. `record <page> <action>`, or `start`, the actions and `stop` for more than one;
   3. the same again, twice more. Counts must repeat; times are given as the middle one.

   Keep each measurement as it comes (`EVID-02`); `new <slug>` prints the id:

   ```sh
   bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh record <page> <action> 2>/dev/null | bash ${CLAUDE_SKILL_DIR}/../claim-challenger/scripts/evidence.sh save <id> proof '<url>: <the action, in words a person can repeat>'
   ```

   A load is `load <page> <url>`. For "slower the longer it is open", record the action once and then ten times (`REACT-SLOW-06`).
4. **Find the cause.** Take the component with the most time, or with the most renders when times are close, and follow it up: what started the commit, which prop or context changed, where that value is made. Open those lines. Name the cause with the rule ID of [reading.md](references/reading.md) § 3, after reading that rule's line in the skill that owns it.
5. **Prove it** (`REACT-SLOW-04`, `EVID-01`). Copy the project to a temporary folder (its `node_modules` linked), change only the cause there, serve it on another port, and measure the same scenario. Save it as `counterproof`, then the original once more as `return`. Not possible: the cause is reported as `measured`, not `proven`, and step 6 is skipped.
6. **Have it judged** (`EVID-05`). Stop the browser, keep both servers up, and use the skill `claim-challenger` with the cause as a claim of the kind `cause` (`file:line`, what it does, the renders it makes), the evidence id, the repository root, the copy, and both addresses; in hunt, all the causes in one call. Never the reasoning. `holds`: proven. `unproven`: get what is missing and ask once more, else `measured`. `refuted`: back to step 4. Two calls at most. Save each answer as `verdict`.
7. **Give the time a person gets** (`REACT-SLOW-03`), when the report claims a time: a production build in a temporary folder (`vite build --outDir <temp>`, `vite preview --outDir <temp>`), the same scenario. Then stop the browser and what was started, and compare `git status --short` with step 1.
8. **Fix.** Hand the measurement to `react-performance` as its baseline and follow it: the cheapest fix first, its test, its checks. Then repeat step 3 with the same scenario. Counts went down and nothing else went up: save it as `counterproof` and have the cause judged as in step 6, with the diff of the fix in place of the copy. The same: undo the change and go back to step 4.
9. **Hunt.** One screen; none named: ask which. Record the load, then each main interaction: type, select, open and close, filter, change tab, scroll, and leave it alone for five seconds. Report, by time taken from the person:
   - an interaction over 200 ms, or a long task;
   - a component with many avoidable renders inside a slow interaction;
   - commits while nothing happens;
   - nodes, listeners or timers that grow at each repetition.

   Prove each cause as in step 5, one at a time, then step 6 once for all of them.

## Rules

- **`REACT-SLOW-01`** decision. A cause is named only after the slow interaction was measured on the running screen (`PERF-01`). Why: the component that looks heavy in the code is often not the one that takes the time.
- **`REACT-SLOW-02`** trap. The screen is measured with as much data as the real one, and the report gives the amount. Why: with ten rows every design is fast.
- **`REACT-SLOW-03`** trap. Development times only rank components; a time given as what a person waits comes from a production build. Why: development React runs extra checks, and `<StrictMode>` renders twice, so the same click took 392 ms in development and 184 ms in production.
- **`REACT-SLOW-04`** decision. A cause is proven when the same scenario, with only that cause removed, renders less. Counts decide; a time moves by itself (`REACT-PERF-12`). Why: a faster second run is usually a warm cache.
- **`REACT-SLOW-05`** trap. React is blamed only for the time it takes: render time is compared with the whole interaction first. Why: a slow request, a heavy handler or a layout of thousands of nodes is not fixed by rendering less often.
- **`REACT-SLOW-06`** trap. Growth is judged by repeating the action, never by one recording. Why: the first use mounts things that rightly stay; only what grows at every repetition is a leak.
- **`REACT-SLOW-07`** trap. An avoidable render is a finding only inside an interaction that is slow, or when its count grows with the data. Why: a footer rendered again costs nothing, and the memoization to avoid it does not.
- **`REACT-SLOW-08`** decision. Every cause has its evidence folder and its verdict, however simple; one that has none is written as `measured, not judged`, with why. Why: the cause that looks obvious is the one nobody checks.

## Report

```text
react-perf-hunter <trace|fix|hunt>: <screen>: <interaction>; <amount of data>
React:     <version>, compiler <on|off>; measured on <development | production>
Measured:  <interaction> <ms> (3 runs); commits <n>; components rendered <n>, avoidable <n>; long tasks <list>
Where:     React <ms or share>; handlers <ms>; the rest <ms>
Cause:     <file:line> — `<line>` — <how it makes the slowness> — <rule ID> — <proven | measured>
Proof:     with it: <counts, ms>; without it: <counts, ms>; back: <counts, ms>
Judge:     <holds | unproven | refuted | not asked: why> — <what it saw for itself>
Evidence:  <folder>
Ruled out: <suspect> — <number that clears it>
Fix:       <file:line> — <change> (<ID>); <counts and ms before → after>; <tests>      # fix; trace: the change suggested
Findings:  <ms or count> — <file:line> — <cause> — <rule ID> — <interaction that shows it>   # hunt
Growth:    <nodes, listeners, timers after 1 and after 10, or not checked>
Open:      <what was not measured, question>
Running:   <nothing | what and why>
```

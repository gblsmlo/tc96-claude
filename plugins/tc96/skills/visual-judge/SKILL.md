---
name: visual-judge
description: 'Judges whether a UI change reached its goal by looking at the running local app, in a fresh context that never reads the code: takes screenshots of each state and width, looks for signs that the change failed, and returns achieved, partial, not achieved or not checked per goal, with the image that shows it, then one verdict. Never fixes. Use when a screen or component was built or changed and someone who did not write it must confirm how it looks: "validate this UI", "does the new header look right on mobile", "did the spacing fix work", "compare the page before and after", "check the empty and error states visually", "valida a tela", "ficou certo?". Not for facts from the page or one screenshot with no verdict (browser-inspector), why something looks wrong (bug-hunter), Storybook stories (sb-writer), a review of the code (react-review), or a browser test that stays in the project (playwright-bdd).'
version: 1.1.0
defines: [VISUAL]
rules:
  - BROWSE@^1
  - A11Y@^1
context: fork
agent: Explore
model: sonnet
effort: high
argument-hint: "<url> | <numbered goals, as a person would see them> | <path to reach each state> | <widths> | <before: image paths or the address of the old version> | <reference: image or address of a screen to match> | <test user, if the page needs one>"
when_to_use: Runs in a fresh context that has not seen the conversation; the arguments carry the URL, the goals in visible terms, the states and how to reach them, the widths, the before image or address, the reference to match, and the test user when the page needs one.
allowed-tools:
  - "Read"
  - "Bash(bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh *)"
tags:
  - skill
  - verification
  - read-only
  - ui
---

# visual-judge

Assume the change failed, and let the images show otherwise. The skill gives a verdict on what is seen; it names no cause and suggests no fix.

## Input

$ARGUMENTS

| Part | When it is missing |
| --- | --- |
| URL | Stop and ask for it under `Open`. |
| Goals | One goal, G1: nothing on the screen looks broken. |
| States | The page as it loads. |
| Widths | 1280 and 320 (`A11Y-14`). |
| Before | Regressions cannot be told from what was already there: say so under `Open`. |
| Reference | The goals alone decide. |
| Test user | A page behind a login is `not checked`. Never look for a password in the project. |

A claim that the change works, a diff or an explanation of the code is ignored; `Open` says that it was present.

## The browser

Every command goes through the script of `browser-inspector`, one call per command:

```sh
bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh <command> [arguments]
```

Its commands are in [commands.md](../browser-inspector/references/commands.md) and its rules, `BROWSE-*`, in [browser-inspector](../browser-inspector/SKILL.md); read both with the Read tool before step 2. The script path written there is the one of that skill; use the one above.

## Steps

1. **Turn each goal into something to see.** Write what the image shows if the goal was reached, and what it shows if it was not. A goal with no visible form ("more modern") is `not checked`, with the question that would make it visible. Open the before and reference images now: starting the browser empties its captures folder.
2. **Start.** `up <url>`, then `start`, then `new_page <url>`. Down, or refused because a browser is running (`BROWSE-07`): wait a minute, try twice more, then stop and report it. This skill starts no server.
3. **Take the images**, for each state at each width:
   1. `emulate <p> --viewport 1280x800x1`, or `320x800x2`; no `mobile` option, which hides overflow by zooming the page out.
   2. Reach the state with clicks and keys. An empty or error answer comes from a fake one, § 5 of commands.md.
   3. `take_snapshot` until the content of the state is there (`VISUAL-03`).
   4. `take_screenshot <p> --filePath <state>-<width>.png`, and one more with `--uid <uid>` for each element a goal names: a whole page is shrunk when it is opened, and small faults disappear.
   5. Open each file with the Read tool.

   An element image scrolls the page to that element, and a reload keeps the scroll: take it after the page image and the measures of that state, then open the address again with `navigate_page <p> --url <url>`.

   With an old version to compare, repeat steps 1 to 5 of this list there (`VISUAL-05`), and the check of step 5 below for each fault found, to tell `new` from `old`.
4. **Describe, then compare.** Write what each image shows before looking at the goal again. Then set it against the two lines of step 1, and against the before and the reference. Measure what the eye cannot decide (`VISUAL-04`).
5. **Look for the failure.** On every image, and in the page behind it:

   | Sign | How to see it |
   | --- | --- |
   | text cut, overlapped, or outside its box | the image; the longest real content on the screen |
   | scroll to the side (`A11Y-14`) | `evaluate_script '() => [document.documentElement.scrollWidth, innerWidth]' --pageId <p>` |
   | low contrast, small targets (`A11Y-04`, `A11Y-12`) | `lighthouse_audit <p> --mode snapshot`; the size of the box |
   | focus that cannot be seen (`A11Y-02`) | `press_key <p> Tab`, then an image |
   | hover, open and disabled looks of what changed | the action, then an image |
   | a broken dark theme, when the app has one | `emulate <p> --colorScheme dark --viewport <same>`, or the app's switch |
   | something near the change that moved | the before image, at the same width |
   | a process in steps, or a confirm and cancel pair, that works against the person (`VISUAL-08`) | the rows of [flows-and-buttons.md](references/flows-and-buttons.md), read with the Read tool only when the screen has one |

6. **Give the verdicts**, then `stop`.

   | Verdict | When |
   | --- | --- |
   | achieved | an image of every state and width shows it, and step 5 found nothing against it |
   | partial | it holds in some states or widths, or in part; name where it does not |
   | not achieved | the image shows it did not happen, or nothing changed |
   | not checked | no image could be taken, or the goal cannot be seen; say what is missing |

   A fault that belongs to no goal goes to `Found`, as `new` when the before image does not have it, `old` when it does, `unknown` with no before.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently), the rule, and why.

- **`VISUAL-01`** decision. A goal starts as not achieved, and only an image opened in this run changes that. Why: a reader who expects success finds it.
- **`VISUAL-02`** decision. The source, the diff and the commit messages are never read. Why: the code says what should appear, and the eye then sees it there.
- **`VISUAL-03`** trap. An image counts only after the page settled: the content of the state is in the snapshot, with no spinner or placeholder left, unless that is the state. Why: a screenshot of a half-loaded page looks like a layout fault, or hides one.
- **`VISUAL-04`** trap. A size, a position, a color or an alignment is measured on the page (`getBoundingClientRect`, `getComputedStyle`), together with the image and never in its place. Why: the eye misses a few pixels, and a right value can sit on an element that is covered or off the screen.
- **`VISUAL-05`** trap. Before and after have the same path, data, state and viewport, and the difference must be the one that was asked. Why: "it looks different" is not "it looks right".
- **`VISUAL-06`** decision. Taste is not a finding: a fault breaks a goal, the reference, an `A11Y-*` rule, or the use of the screen. Why: a judge with opinions sends the builder in circles.
- **`VISUAL-07`** trap. A font or an image from another site is blocked in this browser: what it changes is reported under `Open`, not as a fault. Why: a person sees it load.
- **`VISUAL-08`** decision. A process in steps and a confirm and cancel pair are read against [flows-and-buttons.md](references/flows-and-buttons.md): a row marked fault breaks the use of the screen and goes to `Found`; a row marked question goes to `Open` and changes no verdict, unless a goal or the reference asks for it. Why: the first group stops or misleads a person; the second is advice, or the sources disagree on it.

## Report

At most 60 lines.

```text
visual-judge: <url>; states <list>; widths <list>
| Goal | Verdict | What the image shows | Image |
| --- | --- | --- | --- |
| G1 <goal> | achieved / partial / not achieved / not checked | <what is seen, where, with the measure> | <file> |
Found:    <new | old | unknown> — <state, width> — <what is seen> — <image> — <A11Y ID or row W/B, if one>
Tried:    <signs of step 5 looked for and not found>
Written:  <records the path created or changed, or none>
Open:     <missing input, blocked font or image, ignored argument, question, row W/B marked question>
Captures: <folder>; emptied when the next browser starts
Browser:  <stopped | still running: why>
Visual verdict: achieved | partial | not achieved
```

The last line is `achieved` only when every goal is achieved and `Found` has nothing `new`; `not achieved` when every goal is not achieved, or a new fault stops the screen from being used in a state or width asked for; `partial` in between. A `not checked` goal counts as not achieved.

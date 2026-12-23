---
title: Roadmap — moon, Expo and Tauri in the monorepo setup, validated in tc96-mono
kind: review
description: "The order in which moon, Expo (apps/mobile) and Tauri (apps/desktop) enter the harness: the decisions taken, the stack guides written first, the validation of each guide in tc96-mono with its steps, proofs and stop conditions, and what is promoted to the templates after it. Read before changing the guides stack/monorepo/moon.md, stack/typescript/expo.md or stack/rust/tauri.md, before working on the native apps of tc96-mono, or before adding their options to new-project.sh."
status: accepted
rules: [KNOW, WRITE, MOON, EXPO, TAURI, TOOL, TEST]
---

# Roadmap: moon, Expo and Tauri in the monorepo setup

## Contents

1. Goal
2. Decisions
3. Do Tauri and React Native overlap?
4. How the validation works
5. Step A: moon
6. Step B: the repository
7. Step C: mobile
8. Step D: desktop
9. Step E: CI
10. Step F: promotion to the harness
11. Status
12. Open questions
13. Sources

## 1. Goal

Give the monorepo setup a task runner and two optional native apps. Each tool
is written down here first, then validated in tc96-mono, and enters the
templates only after that.

## 2. Decisions

Taken by the owner on 2026-12-23.

| # | Decision |
|---|---|
| 1 | tc96-mono covers native apps; the line of its vision that excluded them is reverted. |
| 2 | Tauri only on the desktop, React Native only on the phone. |
| 3 | `apps/mobile` and `apps/desktop` are optional: each project takes none, one or both. |
| 4 | moon is responsible for the tasks, on 3.0.0-alpha.2. It replaces decisions 1 and 5 of the [moon proposal](2026-12-21-moon-task-runner.md). |
| 5 | Bun 1.5; React in the catalog follows the version the Expo SDK needs. |
| 6 | Mobile, and the desktop if it needs one, have a `tsconfig` of their own. |
| 7 | Documentation comes first, in this repository; tc96-mono validates it. |

## 3. Do Tauri and React Native overlap?

Only on the phone, where Tauri 2 also builds. The split of decision 2 removes
the overlap.

| | Tauri | Expo (React Native) |
|---|---|---|
| Interface | a web page in the system's webview | native components |
| Windows, macOS, Linux | yes | not its target |
| iOS, Android | yes, in a webview; left off here | yes, its target |
| Uses `packages/ui` | yes | no: it depends on the DOM |
| Extra language | Rust | none, until a native module is written |

One tool for both would be Tauri, and its price is a phone app that is a web
page. The price of the split is a second set of screens; contracts and rules
are still shared.

## 4. How the validation works

Each guide starts at version 0.1.0, with what was read and not run listed in
its "Sources". A step of tc96-mono runs the guide as it is written:

1. Follow the guide's setup without outside help.
2. Record each place where the guide was wrong, silent or not needed.
3. Correct the guide here, in the same step.
4. The guide goes to 1.0.0 when every proof of its step passes.

A step stops and goes back to the owner when a proof needs a rule of a guide to
be broken, or a decision of § 2 to change.

## 5. Step A: moon

Guide: [moon.md](../../plugins/tc96/docs/stack/monorepo/moon.md). Where:
tc96-mono, branch `release-v0.3.0`, pull request #213 (first #211).

| Proof | How |
|---|---|
| CI green with moon in place of the planner | the checks of #213 |
| No false green | the nightly job of `MOON-05`, green for two weeks on `main` |
| A generated native file does not invalidate the cache | a planted file under `src-tauri/target`, `MOON-07` |
| Bun version equal in both files | a test, `MOON-04` |

## 6. Step B: the repository

Where: tc96-mono, branch `release-v0.3.0`, pull request #213 (first #212).

| Proof | How |
|---|---|
| Vision and decision records say what § 2 says | tc96-mono `docs/decisions/0019` and `0020` |
| React equals the version React Native embeds (`EXPO-01`) | the catalog at 19.3.0; tests of the React workspaces |
| `apps/mobile` cannot import `packages/ui`, `react-dom` or a server package (`EXPO-03`) | a planted import fails `bun run lint` |
| Generated folders out of git, lint and format | `git status`, `bun run lint`, `bun run format:check` |

## 7. Step C: mobile

Guide: [expo.md](../../plugins/tc96/docs/stack/typescript/expo.md). First
delivery: sign in, and the list of the organization's tasks.

1. The API: the `expo()` plugin and an optional scheme in `trustedOrigins`.
   Without the scheme, the API behaves as before.
2. `apps/mobile`: Expo Router, its `tsconfig`, one file that reads the
   environment, the auth client, the typed API client.
3. Two screens: sign in, tasks. The validation of the form comes from the auth
   family's schemas, and the task from its contract.
4. The scenarios in `test-cases/`.

| Proof | How |
|---|---|
| A sign-in from the scheme is accepted, and another scheme refused | an API test, without a device |
| The scheme never enters the browser origins (`EXPO-04`) | an API test |
| Requests and failures are read as the web reads them | `bun test` in `apps/mobile` |
| Types pass with the app's own `tsconfig` | `moon run apps/mobile:typecheck` |
| One copy of React and React Native (`EXPO-02`) | `bun.lock` |
| The app bundles for both systems | `expo export` for Android and iOS |
| Sign in, see the tasks, close and open the app still signed in | by hand, on a device or an emulator |

## 8. Step D: desktop

Guide: [tauri.md](../../plugins/tc96/docs/stack/rust/tauri.md). First delivery:
a window with the admin, and a notice page when it does not answer.

1. The packages of the guide's § 4 on the machine.
2. `apps/desktop` as a shell, with `capabilities/` empty.
3. The offline page and the navigation limits of `TAURI-05`.

| Proof | How |
|---|---|
| The admin's address is fixed and `https` outside development (`TAURI-06`) | a Rust test |
| Navigation outside the project's origins is refused (`TAURI-05`) | a Rust test |
| The remote page cannot call the system (`TAURI-02`) | a call from the page's console is refused |
| Sign in through the site and land in the admin, then reopen still signed in | by hand, in the window |
| The notice page shows without a network | by hand |

If the sign-in proof fails, the step stops: own screens or a community plugin
is a new decision.

## 9. Step E: CI

- `test` and `typecheck` of the phone app run in the moon job. The Rust tasks
  (`rust-check`, `rust-test`) need Rust and the webview packages: a job of their
  own, only when `apps/desktop` changes.
- Installers and store builds have a workflow of their own, by tag or by hand:
  one runner per system for Tauri, EAS for the phone.

| Proof | How |
|---|---|
| A pull request that touches neither app runs none of their tasks | the moon summary of one such pull request |
| The time of the moon job does not grow for that pull request | before and after, from the job's own report |

## 10. Step F: promotion to the harness

Starts when the guides are at 1.0.0.

| Change | Where |
|---|---|
| `--moon`, `--mobile`, `--desktop`, only with `--monorepo` | `bin/new-project.sh` |
| The guides projected only with their option | a manifest per option beside `templates/base/knowledge.txt` |
| Rows of the guides | `plugins/tc96/docs/README.md` § 6, `templates/base/docs/stack/README.md` |
| `apps/mobile` and `apps/desktop` rows | `templates/monorepo/docs/STRUCTURE.md` |
| One consumer with the three options | `tests/consumers/` |
| The stop hook runs the scope through moon when the project has it | `plugins/tc96/hooks/bun-verify.sh`, `tests/hooks.sh` |
| Levels that know the native apps | the skill `project-audit` |

Until then the three guides are in the plugin and in no index: every index is
projected into projects that do not receive the guides.

## 11. Status

| Step | State |
|---|---|
| Guides, first version | written |
| A: moon | #213 open; the cache proof with a planted native file passed; two weeks of nightly pending; no test for `MOON-04` |
| B: repository | done on `release-v0.3.0`; planted import refused, tests of the React workspaces passed |
| C: mobile | the API and `apps/mobile` done on `release-v0.3.0`; every proof of § 7 passed but the last, by hand on a device or an emulator |
| D: desktop | `apps/desktop` done on `release-v0.3.0`; every proof of § 8 passed on Linux with test sites; the real admin in the window, by hand, is left |
| E: CI | not started |
| F: promotion | not started |

## 12. Open questions

- Component tests on the phone: `jest-expo` is a second test runner beside
  `bun test`. The first delivery does without it.
- Two weeks of green nightly need moon on `main`, and #213 is what puts it
  there. The owner merges it before the proof is complete, or the job runs by
  hand on the branch.

## 13. Sources

- The three guides, each with its own sources.
- tc96-mono: pull requests #206 to #213, `docs/product/vision.md`,
  `docs/decisions/`, read on 2026-12-23.
- The conversation with the owner on 2026-12-23: § 2.

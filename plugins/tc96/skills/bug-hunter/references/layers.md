---
description: How to find the first place where a value is wrong, the usual suspects by symptom, and the skill that owns each layer.
---

# Layers: finding the first wrong place

## Contents

1. The crossings
2. Where to start, by symptom
3. The owner of each layer
4. When it used to work
5. When it fails only sometimes

## 1. The crossings

A value crosses these places on its way to the screen. Check it at each one,
starting in the middle: one check there discards half of the path.

| Crossing | How to see the value |
| --- | --- |
| stored row | a read-only query on the local database |
| what the store returns | a script or test that calls it |
| what the use-case returns | the same |
| response body | a request to the local server, or the network list of `browser-inspector` |
| what the client keeps | a logpoint on the line that reads the response |
| what the component receives | a logpoint in the component |
| what the page shows | the snapshot of `browser-inspector` |

A write goes the other way: what was typed, the request body, what the server
validated, what the use-case decided, the stored row, and what the screen says
at the end.

## 2. Where to start, by symptom

| Symptom | Look first at |
| --- | --- |
| wrong value on screen | the response body: right there, the bug is in the client; wrong, it is in the server |
| an exception on screen | the stack at the source line, then who supplied the missing value |
| the screen says it worked, the data did not change | the status of the request, then whether the client reads it |
| 4xx | the request body against the schema of the route |
| 5xx | the log of the server, then the same call on the use-case |
| right after a reload, wrong before it | the client's cache and state |
| wrong for one person or record only | that record, compared with one that works |
| wrong on one machine or in CI only | versions, environment variables, time zone, order of tests |
| slow | a measurement of each crossing, before any reading of code; a React screen goes to `react-perf-hunter` |
| a red test | the test alone, then the suite: red only in the suite is shared state |

The line that throws is where the bad value was used, rarely where it was
made. Guarding that line hides the bug.

## 3. The owner of each layer

| Layer | Skill |
| --- | --- |
| components, hooks, forms | `react-review`, debug |
| remote data, cache, routes, search params | `tanstack-review`, debug |
| slow render | `react-perf-hunter` |
| large bundle | `react-performance` |
| HTTP route, hooks, Eden call | `elysia`, review |
| schema, parsing, environment variables | `zod`, review |
| queries and single writes | `drizzle-query`, review |
| lost update, partial write, double write | `drizzle-transaction`, review |
| columns, constraints, migrations | `drizzle-schema`, review |
| capability placement, imports in a monorepo | `mono-review` |
| the test itself | `bun-test`, `cucumber`, `playwright-bdd`, review |

A layer with no skill, or a project with other tools: read the code and the
tool's official docs, and write `none` as the rule.

## 4. When it used to work

1. `git log --oneline -- <files of the path>` since the last time it worked.
2. When the reproduction is a command and the range is long, bisect in a
   temporary worktree, never in the person's checkout:
   `git worktree add --detach <temp> HEAD`, then in it `git bisect start
   <bad> <good>` and `git bisect run <command>`. Remove the worktree at the end.
3. No commit explains it: compare the lockfile, the environment and the data.

## 5. When it fails only sometimes

- Run the reproduction ten times and give the count; two results are not a rate.
- Look for what differs between runs: order, clock, random values, a shared
  record, two requests in flight, a timeout.
- Force the suspect: delay one response, run in parallel, freeze the clock. A
  bug that can be made to fail every time is reproduced.

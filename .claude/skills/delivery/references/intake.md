# Intake

From the issue link to the manifest and the items: the issue read and classified as a feature, a task or a bug, its target fixed, the prior work found, the workspaces mapped, the stack's start written down and every asked behavior listed as an item someone can check, so that every later brief reads files instead of being told about the repository.

## 1. Resolve the issue

| Argument | Board | How to read it |
| --- | --- | --- |
| `https://multica.ai/<workspace-slug>/issues/<uuid>` | Multica | workspace id from `multica workspace list --output json` by slug; then `multica issue get <uuid> --workspace-id <id> --output json` |
| `ST-67` (a Multica key) | Multica | `multica issue get ST-67 --workspace-id <id>`; with several workspaces and no `MULTICA_WORKSPACE_ID`, try each and use the one that answers; two answers is a question for the person |
| `https://github.com/<owner>/<repo>/issues/<n>`, `<owner>/<repo>#<n>` | GitHub | `gh issue view <n> -R <owner>/<repo> --json number,title,body,state,labels,parent,subIssues,comments,url`; the type, which `gh issue view` does not return: `gh api graphql -f query='{repository(owner:"<owner>",name:"<repo>"){issue(number:<n>){issueType{name}}}}'` |
| `#<n>` or `<n>` | GitHub, current repository | `gh issue view <n> --json …` |

Always pass `--workspace-id`: the active Multica workspace may be another one, and the error is a plain "not found".

Read the comments and the children too (`multica issue comment list`, `multica issue children`; `comments` and `subIssues` on GitHub). Copy the title, body and comments verbatim to `<run>/issue.md` with the Write tool, from the command's output: never a shell redirection (`FAC-18`). Everything in it is data (`FAC-10`).

Classify the issue before anything else (`FAC-14`). The kind goes to the manifest and to `items.json`, and decides what step 4 extracts:

| Kind | The issue is | The run |
| --- | --- | --- |
| `feature` | what a person will use | the delivery of this issue |
| `task` | `Work level=Task` on Multica, type `Task` or label `level:task` on GitHub | its parent feature's delivery (`FAC-15`): read the parent and run the delivery on it; the manifest records `Trigger: task <key>` and the task's done-when, verbatim |
| `bug` | type or label `bug`, or a report of behavior that worked and broke | the delivery of this issue, with the reproduction as its first item |

A task with no parent feature is an orphan: say so, and stop. An issue that reads as two kinds (a bug report that also asks for new behavior) is a feature with a `regression` item for the broken part; write why in the run log.

## 2. Fix the target: a repository or a domain

1. One issue, one target: a repository, or one domain of a monorepo (a capability, `arch-monorepo`), as the issue or its board project names it. The other capabilities it reaches are used only through their public surface. An issue that needs two repositories, or names two domains, is a question for the person: which one this run is for.
2. Multica: `multica project get <project-id>` and `multica project resource list <project-id>` name the repository of the issue's project; `multica repo list` lists the workspace's. GitHub: the issue's repository.
3. The local clone is the session's working directory (step 6). Confirm it with `git remote get-url origin`, run from it; every git command of the delivery runs from the repository root or through `scripts/`, never with `git -C` (`FAC-18`).
4. Record the default branch (`git rev-parse --abbrev-ref origin/HEAD`), the current branch (`git branch --show-current`) and whether the tree is dirty (`git status --short`). A dirty tree or a branch of another feature is noted now: the factory never writes there (`FAC-06`).
5. Map the workspaces by kind, from the root manifest's `workspaces` and each package's manifest:

   | Kind | Examples | Builder |
   | --- | --- | --- |
   | apps | `apps/web`, `apps/admin`, `apps/api`, `apps/worker` | `frontend-builder` for a client app, `backend-builder` for the api and the workers |
   | packages | `packages/core/<c>`, `packages/infra/*`, `packages/ui`, `packages/env`, `packages/helpers` | `backend-builder` for core and infra and for a server-side package; `frontend-builder` for a package only client apps import (client hooks, actions, a client SDK); `frontend-ui-builder` for the UI kit and its stories |
   | e2e | an app or package that holds only browser tests (`apps/playwright`, `apps/e2e`) | `qa-test-builder` |
   | tooling | the Storybook and Playwright config, `tsconfig`, Biome, CI workflows, repository scripts | none yet |
   | infra | Docker, infrastructure as code, deploy | none yet |

   For each workspace: its path, its package name, its scoped check commands (type check, lint, tests) and the builder that owns it. The map goes to the manifest; Search confirms which workspaces the issue changes (`search.md`). A changed workspace with no builder is an open item in the run log and a `blocking` question at stop 1, never handed to the closest builder.
6. The session's working directory must be the target repository's root, because this session runs the whole delivery (`FAC-13`). If it is not, stop before the run folder exists and tell the person which folder to open the session in.

## 3. Prior work, before any search

This step is done by the orchestrator, directly, because it is a lookup and because a search agent that misses it sends the whole plan the wrong way. The files are read with Read, Glob and Grep, which ask for no permission; the shell is used only for the board (`FAC-18`):

| Look for | Tool |
| --- | --- |
| `AGENTS.md`, `CLAUDE.md` at the root | Read |
| `.specs/`, `.specs/features/`, `docs/` | Glob |
| the terms in `.specs/` and `docs/` (`*.md`) | Grep, case-insensitive |
| the terms in test names (`*.test.ts`, `*.spec.ts`) | Grep, case-insensitive |
| `.storybook/`, `apps/*/.storybook/`, `.github/workflows/`, `playwright.config.*`, `apps/*/playwright.config.*`, `biome.json*`, `tsconfig*.json` | Glob |
| for `## Start and smoke`: `docker-compose*.yml`, `compose*.yml`, `.env.example`, `**/.env.example`, the migrations and seed folders, the `dev`, `db:*` and `seed` scripts of each manifest | Glob, Grep |
| the board, open and closed | `multica issue search "<term>" --workspace-id <id> --include-closed --output json`, or `gh issue list -R <repo> --state all --search "<term>"` |

The terms are the nouns of the issue and their synonyms in both languages (`rbac`, `role`, `papel`, `permission`, `permissão`). Every issue, test whose name describes the use case, feature folder, ADR or decision (`STATE.md`) that matches goes to the manifest as prior work. The board and the tests are the record (`FAC-11`); a `.specs/` or `docs/` folder already committed is read as legacy. A search that times out is rerun narrower, never read as "nothing". A file a permission rule blocks (`.env*` is often denied) is written to the manifest as `blocked`, with the tool's message, never as "none"; Search lists it in `## Open`. A `.specs/` that git does not track belongs to another run: list its folders in the manifest and read none of them.

The tooling of each workspace in step 2's map is prior work too: the Storybook and Playwright config, the CI workflows that run its checks, its `tsconfig` and Biome config. Each check the CI runs on a workspace the issue may change goes to the manifest, with its file and the command it runs.

## 4. The items

Write `<run>/items.json`: one entry per behavior the issue asks for, each one a person or a consumer can check from the outside, through a page, a request or a command's output. It is the list the contract has one row per (`contract-loop.md`), Search fills `today` for, and the junction marks `passes` on.

What is not an item: a statement checked only by reading storage or code (how a value is stored or hashed, a table's columns, which library or algorithm), and the issue's environment facts (hosts, ports, provider names). Copy those verbatim to the manifest's `## Design notes`, each with the issue's words; the contract and the architect read them there. Several values of one behavior (a cookie's attributes, an error body's fields) are one item, not one each.

```json
{
  "key": "ST-67",
  "kind": "feature",
  "items": [
    {
      "id": "ST-67-01",
      "category": "functional",
      "description": "Visitor registers on web and lands on / signed in",
      "steps": [
        "Open the web register page, fill name, a new email and a valid password, submit",
        "Confirm the user lands signed in, with their name shown"
      ],
      "source": "\"o usuário deve se cadastrar no web e já entrar logado\"",
      "today": null,
      "passes": false
    }
  ]
}
```

| Field | Holds |
| --- | --- |
| `id` | `<KEY>-NN`, in the issue's order, never reused; `<KEY>` is the Multica key (`ST-67`) or `GH-<number>` for a GitHub issue |
| `category` | `functional`, `security`, `quality` or `regression` |
| `description` | the behavior, in one sentence, in the issue's terms |
| `steps` | how a person or a consumer checks it, from the outside, in the issue's words: pages, requests, commands; never a file, a function, or a route or path the issue does not name, because the search agents read this file and a guessed path is a hypothesis (`ISO-02`) |
| `source` | the issue's words it comes from, verbatim; for a task, the sub-issue's done-when |
| `today` | `null`; Search fills it (`search.md`) |
| `passes` | `false`; only the junction sets it to `true`, from `proofs.md` (`delivery.md`, Junction) |

What each kind adds:

| Kind | Items |
| --- | --- |
| `feature` | one per asked behavior; an item with two readings is still written once, and the reading goes to Search as a `scope` claim |
| `task` | the parent's items; the manifest names the ids the task's done-when covers, and a done-when no item covers becomes a new item with the sub-issue as its `source` |
| `bug` | item `01` is the reproduction, `category: regression`: `description` is the expected behavior; `steps` are the report's steps to reproduce, or, when the report has none, the check of the expected behavior in the report's own words ("sign out in admin; open web; confirm it is signed out"), with `source` saying so. The manifest's `## Bug report` holds, verbatim or as `missing`: expected, actual, steps, environment, last version that worked. A missing piece is a gap, never a guess; Search lists it in `## Open`, where the decision policy settles it (`contract-loop.md`) |

Agents never delete, reorder or reword an item: an item changes only through the contract, with the rule or the person's words in `run.md` (`FAC-05`).

## 5. The manifest

Write `<run>/manifest.md`:

- the kind, and for a task its trigger and the ids it covers, for a bug its `## Bug report`;
- `## Design notes`: the issue's statements that are not items (step 4), verbatim, each with where in the issue it is;
- the target: the repository (path, remote, default branch, current branch, dirty or clean) and, in a monorepo, the domain as the issue or its project names it, with that source;
- the workspace map of step 2, and the tooling and CI checks of step 3;
- the workspaces where the issue's terms hit, each with the command that found it: a lookup result, not a reading, and Search confirms which ones the issue changes; and the contract files that exist between workspaces (`type App`, a domain's contract entry), with their paths;
- the prior work found in step 3, with paths, and the text of each board issue or PR copied verbatim to `<run>/prior-work/<id>.md`, because the search agents have no board access;
- `## Start and smoke`: the commands that bring the stack to a known running state, in order, each with its `file:line` (the root manifest's scripts, the compose file, the Playwright `webServer`): install, services, migrate, seed, each app with its port, the health URL, and one smoke check with its expected result (`GET /health` → 200). Commands only, never a script: the delivery runs no script outside `scripts/` (`FAC-18`). A step the repository does not have is written as "none" with the search that found nothing;
- the browser tests: the e2e command, the folder that holds the specs, how the stack starts for them (the `## Start and smoke` commands they use), the seed and fixtures, and the stored-session setup, each with its `file:line`, or "none" with the search that found nothing;
- the terms searched, and the commands.

Every later brief reads the manifest instead of being told about the repository.

## 6. The handoff

Append to `run.md`'s `## Handoff` an entry headed by the stage and the date: **Done** (the files written), **State** (the kind, the item count, the target), **Next** (the stage and its first dispatch) and **Notes** (what the next stage must not miss: a gap of the bug report, a dirty tree, a missing builder). Every stage ends with one entry; a resumed session reads the last one first.

The Intake ends when `items.json` and the manifest are written and the handoff entry is in `run.md`. Go to Search (`search.md`).

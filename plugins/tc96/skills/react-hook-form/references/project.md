---
description: Which versions a project uses, the project checks, the report and what needs the person's yes.
docs:
  - https://react-hook-form.com/docs
  - https://github.com/react-hook-form/resolvers
---

# Project

What to read in the project before touching a form, the project's checks,
the report shape and what needs the person's yes. Every skill that writes or
reviews React Hook Form code reads this file first.

## 1 Which versions

Run the script on the files the task touches; for a file that does not
exist yet, on the folder that will hold it:

```bash
python3 ${CLAUDE_SKILL_DIR}/../react-hook-form/scripts/rhf_version.py <file-or-folder> [...]
```

`${CLAUDE_SKILL_DIR}` is the folder of the skill that runs the command, set
by Claude Code; the path above works from any skill of the package. The
script needs Python 3.8 or later and changes nothing. It maps each path to
its project (the folder of the nearest `package.json`) and prints one line
per project, then a summary:

```text
/srv/shop/apps/web: react-hook-form 7.93.0 (/srv/shop/node_modules/react-hook-form); @hookform/resolvers 7.0.22 (/srv/shop/bun.lock); zod 4.6.7 (/srv/shop/node_modules/zod); react 19.3.1 (/srv/shop/node_modules/react)
1 project(s), 0 without a resolved react-hook-form or react
```

A version comes from `node_modules/<package>/package.json` walking up, else
the nearest lockfile (`bun.lock`, `package-lock.json`, `pnpm-lock.yaml`,
`yarn.lock`; two majors are narrowed by the `package.json` range), else the
range in the nearest `package.json`. A range is printed as found (`^7.50.0`).

| Exit | Means |
| --- | --- |
| 0 | every project resolved `react-hook-form` and `react` |
| 1 | at least one project has `react-hook-form` or `react` `not installed` or `unknown` |
| 2 | wrong arguments or a path that does not exist; nothing was checked |

Then, per project; the first matching row wins:

| Result | Do |
| --- | --- |
| `react-hook-form not installed` | Stop: adding it needs the yes of § 4. |
| `react-hook-form` 8.x (alpha or beta) | Stop and ask: "`<project>` is on react-hook-form `<version>`, a pre-release this skill does not cover. Go on with the v7 rules, or stop?" |
| `react-hook-form` 7.x older than a rule's `since:` | Use the rule's Notes for an older form; with none, ask to upgrade as § 4 says. |
| a schema is needed and `@hookform/resolvers not installed` | Ask to add it (§ 4); until then, validate with `register` rules, not a resolver. |
| `@hookform/resolvers` below 5.1.0 with zod 4 | `zodResolver` does not accept a Zod 4 schema before 5.1.0 (5.0.x has no `_zod` branch). Ask to upgrade (§ 4). |
| `zod` resolved | Decide the Zod API of each schema file with `../../zod/references/project.md § 1`; write Zod as the zod skill says. |
| `unknown` (`catalog:`, `workspace:`, two majors) | Read the version from the workspace catalog in the root `package.json`, or from `bun pm ls <package>` / `npm ls <package>`, then decide as above. |
| exit 2, or `python3` missing or older than 3.8 | Read the same four places by hand: `node_modules/<package>/package.json`, the lockfile, `package.json`. |
| all of `react-hook-form` 7.x, resolvers 5.1.0 or later, zod 4 | Follow the rule files as written. |

`react-hook-form` 7.x accepts React 16.8 to 19 (`peerDependencies`). A rule
that uses a React 19 API (`useActionState`) names it in its Notes.

## 2 The project's checks

| Check | How | Passes when, or do |
| --- | --- | --- |
| Strict TypeScript | `compilerOptions.strict` in the `tsconfig.json` that covers the file | `true`. When it is not, go on and name it in the report; turning it on needs the yes of § 4. No `tsconfig.json`: the type check is `not run`. |
| JSX | `compilerOptions.jsx` in that `tsconfig.json` | set (`react-jsx` or `preserve`); else name it in the report |
| Type check command | `scripts.typecheck` or a script that runs `tsc` in `package.json`, else `bunx tsc --noEmit` | exits 0 after the change |
| Test command | `scripts.test` in `package.json`, else `bun test` | exits 0 after the change |
| DOM for tests | `@testing-library/react` and a DOM (`happy-dom`, `jsdom`) in `devDependencies`, and the runner's preload or `environment` | present. Missing: the form tests are `not run`; adding them needs the yes of § 4. |

## 3 Report

End every task with this block, in this order. Leave a line out only when it
has nothing to say.

```text
Versions: <project>: react-hook-form <v>, @hookform/resolvers <v>, zod <v> (api <3|4>), react <v> — from § 1
Changed: <file:line> — <what> (<RHF-ID>)
Findings: <file:line> — <RHF-ID> — <one sentence> (existing code read for the task, outside the change)
Checks: type check <command> → <exit>; tests <command> → <exit>; not run: <which and why>
Assumptions: <each default picked without the person's answer>
Open: <each question asked in § 1 or § 4 and not answered yet>
```

## 4 Needs the person's yes

Never do these without a yes in the conversation. Ask with the text given,
and put the question under `Open` until answered.

| Action | Ask |
| --- | --- |
| Add react-hook-form | "react-hook-form is not installed here. Add `react-hook-form@^7` with `<package manager> add react-hook-form`?" |
| Add or upgrade the resolver | "This form needs a schema resolver. Add `@hookform/resolvers@<version>` with `<package manager> add @hookform/resolvers@<version>`?" |
| Change the react-hook-form version | "This needs react-hook-form `<version>` (now `<installed>`). Upgrade it with `<package manager> add react-hook-form@<version>`?" |
| Add test tooling | "Form tests need `@testing-library/react`, `@testing-library/user-event` and `@happy-dom/global-registrator`. Add them as dev dependencies?" |
| Turn on `strict` in `tsconfig.json` | "`<tsconfig>` is not strict, which hides the form's type errors. Turn on `strict`? It may surface other type errors." |
| Change a shared field component's props | "`<component>` is used by `<forms>`. This changes its props. Go ahead and update every caller?" |

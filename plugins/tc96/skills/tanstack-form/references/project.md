---
description: "What to read in the project before writing a form: versions, checks, the report shape and what needs the person's yes."
docs:
  - https://tanstack.com/form/latest/docs/installation
  - https://tanstack.com/form/latest/docs/typescript
---

# Project

What to read in the project before touching a TanStack Form form, the report shape, and what
needs the person's yes. Read by `tanstack-form` and by every skill that points here.

## 1 Which version

Run the script on the files the task touches; for a file that does not exist yet, on the nearest
existing folder that will hold it:

```bash
python3 ${CLAUDE_SKILL_DIR}/../tanstack-form/scripts/tsf_version.py <file-or-folder> [...]
```

`${CLAUDE_SKILL_DIR}` is the folder of the skill that runs the command, set by Claude Code; the
path above works from any skill of the package. The script needs Python 3.8 or later and changes
nothing. The project of a path is the folder of the nearest `package.json` that names
`@tanstack/react-form`, else the nearest `package.json`. It prints one line per project, then a
summary:

```text
/srv/shop: @tanstack/react-form 1.33.6 (node_modules); zod 4.6.7 (/srv/shop/bun.lock); react 19.3.1 (node_modules) -> ok
1 project(s), 0 not ok
```

Each version comes from `node_modules/<name>/package.json` (walking up), else the nearest
`bun.lock`, `package-lock.json`, `pnpm-lock.yaml` or `yarn.lock`, else the range in the
project's `package.json`. `@tanstack/form-core` is printed only when that `package.json` names it.

| Exit | Means |
| --- | --- |
| 0 | every project is `ok` |
| 1 | at least one project is `v2`, `missing` or `unknown` |
| 2 | wrong arguments or a path that does not exist; nothing was checked |

Then, per project:

| Result | Do |
| --- | --- |
| `ok` | Follow the rules. A rule whose `since:` is above the installed version: use its Notes for an older form; when there is none, ask to upgrade as § 4 says. |
| `v2` | Stop. This skill covers 1.x; 2.0 is an alpha with breaking changes (schema errors no longer copied to the form, among others). Ask: "`<project>` uses `@tanstack/react-form` `<version>`, a 2.x alpha this skill does not cover. Go on with 1.x rules anyway?" |
| `missing` | No form library is installed. Whether the form uses one, and which, is `react-form`'s choice; once it chose TanStack Form, adding it needs the yes of § 4. |
| `unknown`, `catalog:` range | Read the version from the workspace catalog in the root `package.json` (`catalog` or `catalogs`) or from `bun pm ls @tanstack/react-form` / `npm ls @tanstack/react-form`. |
| `unknown`, two majors in the lockfile | Same commands; the version the project's `package.json` range matches is the one in use. |
| zod is `missing` or older than 3.24 | A schema cannot be a validator (Standard Schema arrived in zod 3.24). Write validator functions, or ask to add or upgrade zod (§ 4). |
| zod present | Which Zod API each schema file uses: `../../zod/references/project.md § 1`. |
| exit 2, or `python3` missing or older than 3.8 | Read the same sources by hand, in the order above. |

What arrived when, from the release notes (react-form version):

| API | Since |
| --- | --- |
| `useForm`, `form.Field`, `form.Subscribe`, `formOptions`, Standard Schema validators, `createFormHook`, `withForm`, field `listeners` | 1.0 |
| `canSubmitWhenInvalid` | 1.3 |
| listener debounce (`onChangeDebounceMs`, `onBlurDebounceMs`) | 1.4 |
| `parseValueWithSchema` | 1.5 |
| form-level `listeners` | 1.7 |
| `setErrorMap` spreading `fields` onto fields | 1.11 |
| `withFieldGroup`, `createFieldMap` | 1.15 |
| `onSubmitMeta` passed to `onSubmitInvalid` and form `listeners.onSubmit` | 1.16 |
| `onDynamic`, `validationLogic`, `revalidateLogic` | 1.17 |
| `useTypedAppFormContext` | 1.28 |
| `form.FormGroup`, `useFormGroup` | 1.33.0 |
| `useSelector` exported (`useStore` deprecated) | 1.33.1 |

## 2 The project's checks

| Check | How | Passes when, or do |
| --- | --- | --- |
| Strict TypeScript | `compilerOptions.strict` in the `tsconfig.json` that covers the file | `true`; the docs require it for the form's types. When it is not, go on and name it in the report; turning it on needs the yes of § 4. No `tsconfig.json`: the type check is `not run`. |
| TypeScript version | `typescript` in the nearest `package.json` | 5.4 or later (the docs' minimum); below it, name it in the report |
| Version pinned | the `@tanstack/react-form` range in `package.json` | an exact version: the docs say type fixes ship in patch releases. A range is named in the report; pinning needs the yes of § 4. |
| Type check command | `scripts.typecheck` or a script that runs `tsc` in `package.json`, else `bunx tsc --noEmit` | it exits 0 after the change |
| Test command | `scripts.test` in `package.json`, else `bun test` | it exits 0 after the change |
| DOM for component tests | `happy-dom` or `jsdom` and `@testing-library/react` in `package.json`, and the test runner's setup that loads them | present; when absent, test the form logic without React (`testing.md § Form logic without React`) and ask for the DOM setup as § 4 says |

## 3 Report

End every task with this block, in this order. Leave a line out only when it has nothing to say.

```text
TanStack Form: <project>: @tanstack/react-form <version> (<source>); zod <version>; react <version> — from § 1
Changed: <file:line> — <what> (<TSF-ID>)
Zod: <file:line> — <what> (<ZOD-ID>) — schema changes, written by the zod rules
Handed over: <what> — <skill>
Checks: type check <command> → <exit>; tests <command> → <exit>; not run: <which and why>
Assumptions: <each default picked without the person's answer>
Open: <each question asked in § 1 or § 4 and not answered yet; each rule whose since: is above the installed version>
```

## 4 Needs the person's yes

Never do these without a yes in the conversation. Ask with the text given, and put the question
under `Open` until answered.

| Action | Ask |
| --- | --- |
| Add TanStack Form to a project | "TanStack Form is not installed here. Add it pinned with `<package manager> add -E @tanstack/react-form@<latest 1.x>`?" |
| Change the installed version | "This needs `@tanstack/react-form` `<version>` (now `<installed>`) for `<API>`. Upgrade it with `<package manager> add -E @tanstack/react-form@<version>`?" |
| Pin a range to an exact version | "`@tanstack/react-form` is `<range>`; the docs advise an exact version because type changes ship in patches. Pin it to `<installed>`?" |
| Add or upgrade zod for schema validators | "Schema validators need zod 3.24 or later (now `<installed or none>`). Run `<package manager> add zod@^4`?" |
| Turn on `strict` in `tsconfig.json` | "`<tsconfig>` is not strict, which weakens the form's types. Turn on `strict`? It may surface other type errors." |
| Add a DOM test setup | "Form tests need a DOM. Add `happy-dom` and `@testing-library/react` as dev dependencies and a test preload that registers the DOM?" |
| Move a form from another form library to TanStack Form | "`<file>` uses `<library>`. Rewrite it with TanStack Form? Its tests change with it." |

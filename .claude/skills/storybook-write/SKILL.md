---
name: storybook-write
description: Write or review Storybook stories and document a design-system component in six pages — API Reference (MDX), Playground, Stories, Behavior, Usages and Layouts — so every team ships the same structure and rules. Covers file anatomy, typing with `satisfies`, `args` at the three levels, `argTypes` as an exception, tags, the MDX API Reference template and its writing rules, and which page a new story belongs to, citing `SB-CSF-*`, `SB-CTX-*` and `SB-PAGE-*` IDs, with executable self-checks. Use when creating or reviewing a `*.stories.tsx`, documenting a component or moving it off the generated autodocs page, writing an API Reference, building a Playground, deciding between Stories and Layouts, or naming the `title` in a design system. Not for the `play` itself (storybook-test) or configuring the project (storybook-setup).
source: "[Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) · [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md)"
docs:
  - /storybookjs/storybook
tags:
  - skill
  - storybook
  - frontend
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "$HOME/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/../../hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# storybook-write

> **Sources of this skill:** [Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) for each story file and [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md) for the pages of a component, with the [Storybook](../../referencias/storybook.md) hub as the router.
> This skill **does not contain** the text of the rules — it says what to decide and what to check.
> **API surface:** resolve it through Context7 — `/storybookjs/storybook`. Signature, option and per-version behavior come from there; the rule and the ID come from the knowledge base.

Contract this skill implements: [Storybook](../../referencias/storybook.md) § 7.

---

## Step 0 — Discover the path and the project's conventions

```bash
cd <storybook-app>   # the folder that holds .storybook/ (apps/storybook in a monorepo)
bash "${CLAUDE_SKILL_DIR}/scripts/descobrir-caminho.sh"
```

Run every script of this skill from that folder, or pass it the stories path explicitly: from a monorepo root, `descobrir-caminho.sh` finds no `.storybook/` and `autoverificar.sh`'s default `src` checks nothing.

`SB-TS-*` and `SB-RV-*` are **mutually exclusive**, and prescribing the wrong path **fails silently**. If the component does not touch routing, the path changes nothing — but **confirm before assuming**.

Then read the project's own rules before writing: its `AGENTS.md` or `CLAUDE.md` (comments allowed in components? where stories live? which docs page layout?), the `storySort` in `.storybook/preview.*`, and one component already on the six pages, if any. **The project's rule wins over this skill's default**; say so when they differ. Do not write to the project's decision record (an architecture doc, an ADR log) unless the user asks for it: the decisions of a docs change go in the PR description. When the user does ask, write in the project's voice and attribute a decision to the owner only when the user said it is one.

The skill's `biome-format` hook runs only when the skill is loaded as a skill; when you read it by hand, run the project's formatter yourself.

---

## When to use

| Task | Steps |
| --- | --- |
| write or review one `*.stories.tsx` | 1 → 6 |
| document a component, or move it off the generated page | 7.0 (the process, step by step), then 1 → 6 for each file |
| decide where a new story goes | 7.2 |
| write or review an API Reference | 7.3 |

| Situation | Go to |
| --- | --- |
| the `play` inside the story | `storybook-test` |
| configuring the project, an empty sidebar, versions, the `storySort` | `storybook-setup` |
| deciding **at which level** the test goes | `test-design` |
| the component itself | `react-developer` · `react-review` |

---

## Minimum loading

| Order | Load |
| --- | --- |
| 1 | [Storybook](../../referencias/storybook.md) § 2 (mental model) and § 6 |
| 2 | [Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) |
| 3 | [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md) when the task touches a component's pages |
| 4 | [Storybook - Decorators e Contexto](../../referencias/storybook-decorators-e-contexto.md) when the story needs an environment |
| 5 | the path note, **if** the story touches routing |

References in this skill:

| File | What for |
| --- | --- |
| `${CLAUDE_SKILL_DIR}/references/anatomia-e-tipagem.md` | the question that decides the file, `satisfies Meta`, `StoryObj<typeof meta>` |
| `${CLAUDE_SKILL_DIR}/references/args-e-docs.md` | `args` at the three levels, `argTypes` as an exception, tags and the docs page |
| `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md` | the six pages: files, what each holds, Stories × Layouts, Playground, worked example |
| `${CLAUDE_SKILL_DIR}/references/estrutura.md` | the file structure: a component, a node with two root components, a pattern with child nodes |
| `${CLAUDE_SKILL_DIR}/references/escrita-da-api.md` | the API Reference writing rules |
| `${CLAUDE_SKILL_DIR}/assets/api-reference.template.mdx` | the API Reference MDX to copy |
| `${CLAUDE_SKILL_DIR}/references/autoverificacao.md` | the items of both self-checks |
| `${CLAUDE_SKILL_DIR}/references/antipadroes.md` | the grid, with IDs |
| `${CLAUDE_SKILL_DIR}/references/mapa-de-ids.md` | the `SB-*` by satellite and section |
| `${CLAUDE_SKILL_DIR}/references/exemplo.md` | worked case of one story file |
| `${CLAUDE_SKILL_DIR}/scripts/autoverificar.sh` | story self-check: the mechanical items and the ones that require reading |
| `${CLAUDE_SKILL_DIR}/scripts/verificar-paginas.sh` | pages self-check for one component folder |

---

## Step 1 — The question that decides the file

**Each story is a named state, not a demo** (`SB-CSF-04`) — and what distinguishes two stories is **`args`**. If two stories differ by anything else, either the component has two responsibilities, the environment became `args`, or the story belongs to `Layouts` (Step 7.2).

---

## Step 2 — Anatomy and typing

`satisfies Meta<typeof C>` on the `meta`, `StoryObj<typeof meta>` on the stories (`SB-CSF-02`) — that is what makes the `args` autocomplete exist. When the args are not the component's props (Playground, Stories, Behavior), type the meta by that args interface: `satisfies Meta<AlertControls>` and `StoryObj<AlertControls>`. The `Meta`/`StoryObj` import comes from the **framework's package** (`SB-CORE-02`), not from `@storybook/react`.

---

## Step 3 — `args`, and what is **not** `args`

The environment — router, theme, `QueryClient`, session — goes through a **decorator or loader** (`SB-CTX-03`, `SB-CTX-05`), never through `args`. A non-serializable value needs `mapping` to become a control (`SB-CSF-06`).

A variation is composed by **spread**, without mutating `Story.args` (`SB-CSF-05`).

---

## Step 4 — `argTypes` is an exception

If docgen already infers it, `argTypes` is noise (`SB-CSF-08`). A prop's description has **one source** (`SB-DOC-02`): the JSDoc when the project writes it, or the API Reference table when the project forbids comments in components. Never both.

The one prescribed exception is an arg docgen cannot know: the Playground's texts and part toggles (`SB-PAGE-06`). Those get `argTypes` with a `control` and a one-line `description`, kept in one `<component>-controls.ts`.

---

## Step 5 — Self-check

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/autoverificar.sh" <stories-dir>
STORYBOOK_URL=http://localhost:<port> bash "${CLAUDE_SKILL_DIR}/scripts/verificar-paginas.sh" <component-stories-dir>   # when the component is on the six pages
```

`verificar-paginas.sh` checks that every story id the MDX links exists only when `STORYBOOK_URL` points at a running Storybook; without it that check is skipped. Write new files with the editor's write tool, not a shell heredoc: an isolated worktree may refuse shell commands that create files.

**Then, start it and look at the sidebar.** A glob that does not match **raises no error** — it gives an empty sidebar (`SB-CFG-02`). Check the order of the six pages, that `API Reference` and `Playground` are single entries, and open the API Reference: a table that breaks into text has a missing pipe or an unescaped character.

---

## Step 6 — Closing

1. **Empty and error states exist, or their absence was decided** (`TS-TIPO-02`) — they are cheap here and expensive in E2E.
2. **If the story became a test**, the handoff is to `storybook-test`.
3. **If the problem is the component**, and not the story, it is `react-review`.
4. **Run the project's gate** (lint, typecheck, the story tests in every theme project) and report what ran.

---

## Step 7 — The six pages of a component

Rules: `SB-PAGE-01` to `SB-PAGE-10` in [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md). Files, examples and the order of work: `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md`.

### 7.0 The process

Document a component in these steps, in order; each one is detailed, with the check that ends it, in `Order of work` of `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md`.

| Step | Do | Ends when |
| --- | --- | --- |
| 1 | Read the project's rules, the component, the closest precedent on the six pages, the upstream docs | you can name every part and the precedent |
| 2 | Add the component the project's way if it is missing (`sync:coss`), nothing else in the ui package | the registry check passes; only the new file and its manifest entry changed |
| 3 | Read the primitive each part wraps, at the installed version: `data-*`, defaults with context, full enumerations, dropped behavior | every fact has a file and line |
| 4 | Inventory: look/state props → Stories; behavior-only props → Behavior; optional parts and element switch → Playground and Layouts; guarantees → Behavior; real cases → Usages | the list exists |
| 5 | Support files (`-variants`, `-data`, `-controls`, `-layouts`, `-frame`/`-canvas`), laid out as in `${CLAUDE_SKILL_DIR}/references/estrutura.md` | only the ones with something to hold |
| 6 | API Reference from the step 3 notes | no fact rests on the wrapper alone |
| 7 | Playground, Stories, Behavior, Usages, Layouts | — |
| 8 | Behavior held to its rules: one guarantee, every `fn()` asserted, popups closed, nothing the story writes asserted, keyboard reach, bugs reported not locked in | each play would fail if its guarantee broke |
| 9 | Accessibility: no axe exception for the component's own classes; report, then fix with the owner's approval (opacity modifier, never a token) and record the ratios | axe passes in every theme with no exception |
| 10 | Remove what the pages replace, keeping every old guarantee | no old title remains |
| 11 | Sidebar order and links | the six pages in order; links resolve |
| 12 | Verify: Biome, lint, typecheck, both self-checks with `STORYBOOK_URL`, story tests in every theme **twice**, the other stories that render a changed component, a look in the browser | all pass twice |
| 13 | Review against the criteria, then by someone who did not write it; apply and rerun 12 | no criterion fails |
| 14 | Deliver: decisions and component findings in the PR description, never in the decision record unless asked | — |

### 7.1 The pages

| Order | Page | Answers | Changes between its stories |
| --- | --- | --- | --- |
| 1 | `API Reference` | what can I import, pass and style? | — (MDX) |
| 2 | `Playground` | what happens if I change this? | — (one story) |
| 3 | `Stories` | what does each prop value look like? | only `args` |
| 4 | `Behavior` | what does it guarantee? | the guarantee under test |
| 5 | `Usages` | how does it read with real content? | the use case |
| 6 | `Layouts` (optional) | how do its parts combine? | only the structure |

Every story file of the component sets `'!autodocs'` (`SB-PAGE-02`); titles are `<Layer>/<Component>/<Page>`.

### 7.2 Where a new story goes

| The new story… | Goes to |
| --- | --- |
| is the base `render` with another value of a look prop, or of a state prop that changes the look (`loading`, `disabled`) | `Stories` |
| needs another `render`: a part added, removed, repeated or moved, or another element (`render={<a />}`) | `Layouts` |
| shows the parts themselves, not a state | `API Reference` (`Anatomy`, hidden CSF) |
| lets the reader change texts, props and parts at once | `Playground`, as another control |
| carries real text or data | `Usages` |
| checks something with a `play` | `Behavior` |

A story that changes props **and** structure is a `Usages` case, or two stories.

### 7.3 API Reference

Copy `${CLAUDE_SKILL_DIR}/assets/api-reference.template.mdx` into `api-reference.mdx`, attach it to a hidden `api-reference.stories.tsx` (`'!autodocs'`, `'!dev'`, holding `Anatomy`), and write it by `${CLAUDE_SKILL_DIR}/references/escrita-da-api.md`. It describes the component **as it is** — never against its source (COSS, shadcn, "this workspace changed") — and links to the Playground instead of embedding it (`SB-PAGE-05`).

### 7.4 Stories and Playground

The Playground is one story named like its node, with texts, look and state props, one boolean per optional part and, when there is one, the element switch (span, link, button) as controls (`SB-PAGE-06`); a prop with behavior and no look (`submitOnEnter`, `closeOnSelect`) is never a control, it is a Behavior guarantee. `Stories` reuses its args, `argTypes` and `render`, has one story per non-default value of each look or state prop, sets only the prop that names each story, and looks different from `Default` at the default viewport, and **excludes every naming prop from the controls in the meta** (`parameters.controls.exclude`), so `Error` can never become `success` and `Secondary` never becomes loading (`SB-PAGE-07`). A value that cannot hold the base structure (an icon-only size) may adapt it inside `Composed<Component>`, and nothing else may.

A modal or portal component (dialog, alert dialog, sheet) frames `Anatomy` in its own iframe, starts its presentation stories open and queries `screen` in its plays; see the judgment calls in `paginas-do-componente.md`.

### 7.5 Behavior and Layouts

Behavior keeps every guarantee an old `play` tested, one guarantee per story, and asserts every `fn()` a story wires to prove something (shared callbacks may sit in the meta); the `Anatomy` play may stay on the hidden API Reference CSF (`SB-PAGE-08`). Layouts render through `Composed<Component>` with other args whenever it expresses the structure, so they cannot drift from the base; an element swap through `render` is a layout (`SB-PAGE-10`).

---

## Example

A `Button` story file in a design system: an explicit `title`, `satisfies Meta`, four states named by `args`, the theme through a decorator, and the icon (non-serializable) exposed through `mapping`. What habit would produce: one "Playground" story whose `argTypes` rewrite the props docgen already infers — not to be confused with the Playground page, whose controls are texts and parts docgen cannot know.

Full case: `${CLAUDE_SKILL_DIR}/references/exemplo.md`. Six pages of a component: `UI/Alert` in `tc96-parttens`, walked through in `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md`.

---

## Related

- [Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) — source for each story file
- [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md) — source for the pages
- [Storybook - Decorators e Contexto](../../referencias/storybook-decorators-e-contexto.md) — the environment that is not `args`
- [Storybook - Docs e Autodocs](../../referencias/storybook-docs-e-autodocs.md) — the generated page the six pages replace
- `storybook-setup` · `storybook-test` — the sibling skills

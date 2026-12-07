---
name: storybook-write
description: Write or review Storybook stories and document a design-system component in five pages — API Reference (MDX), Playground, Layouts, Behavior and Usages — so every team ships the same structure and rules. Covers file anatomy, typing with `satisfies`, `args` at the three levels, `argTypes` as an exception, tags, the MDX API Reference template, the writing rules of each page, and which page a new story belongs to, citing `SB-CSF-*`, `SB-CTX-*` and `SB-PAGE-*` IDs, with executable self-checks. Use when creating or reviewing a `*.stories.tsx`, documenting a component or moving it off the generated autodocs page, writing an API Reference, building a Playground, deciding what is a layout and what is a usage, or naming the `title` in a design system. Not for the `play`, the pictures or the network mocks (storybook-test), or configuring the project's Storybook (no skill yet: `referencias/storybook-configuracao-e-builder.md`).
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
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "$HOME/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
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

Then read the project's own rules before writing: its `AGENTS.md` or `CLAUDE.md` (comments allowed in components? where stories live? which docs page layout?), the `storySort` in `.storybook/preview.*`, and one component already on the component pages, if any. **The project's rule wins over this skill's default**; say so when they differ. Do not write to the project's decision record (an architecture doc, an ADR log) unless the user asks for it: the decisions of a docs change go in the PR description. When the user does ask, write in the project's voice and attribute a decision to the owner only when the user said it is one.

The skill's `biome-format` hook runs only when the skill is loaded as a skill; when you read it by hand, run the project's formatter yourself.

---

## When to use

| Task | Steps |
| --- | --- |
| write or review one `*.stories.tsx` | 1 → 6 |
| document a component, or move it off the generated page | 7.0 (the process, step by step), then 1 → 6 for each file |
| decide where a new story goes | 7.2 |
| decide where a size, a variant or a state (loading, error, disabled) goes | 7.6 |
| write or review an API Reference | 7.3 |

| Situation | Go to |
| --- | --- |
| the `play` inside the story, its picture, its network mock | `storybook-test`; the guarantee and the page stay here (7.4) |
| configuring the project, an empty sidebar, versions, the `storySort` | no skill yet: [Storybook - Configuração e Builder](../../referencias/storybook-configuracao-e-builder.md) |
| deciding **at which level** the test goes | `test-fundamentals` |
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
| `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md` | the five pages: files, what each holds, layout × usage, writing rules, worked example |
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

**Each story is a named state, not a demo** (`SB-CSF-04`) — and what distinguishes two stories is **`args`**. If two stories differ by anything else, either the component has two responsibilities, the environment became `args`, or the story is a formation and belongs to `Layouts` (Step 7.2).

---

## Step 2 — Anatomy and typing

`satisfies Meta<typeof C>` on the `meta`, `StoryObj<typeof meta>` on the stories (`SB-CSF-02`) — that is what makes the `args` autocomplete exist. When the args are not the component's props (Playground, Behavior), type the meta by that args interface: `satisfies Meta<AlertControls>` and `StoryObj<AlertControls>`. The `Meta`/`StoryObj` import comes from the **framework's package** (`SB-CORE-02`), not from `@storybook/react`.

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
STORYBOOK_URL=http://localhost:<port> bash "${CLAUDE_SKILL_DIR}/scripts/verificar-paginas.sh" <component-stories-dir>   # when the component is on the component pages
```

`verificar-paginas.sh` checks that every story id the MDX links exists only when `STORYBOOK_URL` points at a running Storybook; without it that check is skipped. Write new files with the editor's write tool, not a shell heredoc: an isolated worktree may refuse shell commands that create files.

**Then, start it and look at the sidebar.** A glob that does not match **raises no error** — it gives an empty sidebar (`SB-CFG-02`). Check the order of the five pages, that `API Reference` and `Playground` are single entries, and open the API Reference: a table that breaks into text has a missing pipe or an unescaped character.

---

## Step 6 — Closing

1. **Empty and error states exist, or their absence was decided** (`TS-TIPO-02`) — they are cheap here and expensive in E2E.
2. **If the story became a test**, it follows the Behavior page's rules (7.4), and its `play` is `storybook-test`'s.
3. **If the problem is the component**, and not the story, it is `react-review`.
4. **Run the project's gate** (lint, typecheck, the story tests in every theme project) and report what ran.

---

## Step 7 — The pages of a component

Rules: `SB-PAGE-01` to `SB-PAGE-12` in [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md), on the five-page model decided on 2026-11-23. Files, examples and the order of work: `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md`.

### 7.0 The process

Document a component in these steps, in order; each one is detailed, with the check that ends it, in `Order of work` of `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md`.

| Step | Do | Ends when |
| --- | --- | --- |
| 1 | Read the project's rules, the component, the closest precedent on these pages, the upstream docs | you can name every part and the precedent |
| 2 | Add the component the project's way if it is missing (`sync:coss`), nothing else in the ui package | the registry check passes; only the new file and its manifest entry changed |
| 3 | Read the primitive each part wraps, at the installed version: `data-*`, defaults with context, full enumerations, dropped behavior | every fact has a file and line |
| 4 | Inventory: formations that serve more than one case → Layouts (`Default` first); texts, look and state props, optional parts, element switch → Playground controls; structural states the component ships → the `state` control of each formation; guarantees, each non-default look value and each formation × structural state whose structure differs → Behavior; real cases → Usages, each with the formation it fills | the list exists |
| 5 | Support files (`-variants`, `-data`, `-controls`, `-layouts`, `-frame`/`-canvas`) | only the ones with something to hold |
| 6 | API Reference from the step 3 notes | no fact rests on the wrapper alone |
| 7 | Layouts, Playground, Behavior, Usages, each written by its writing rules (7.4) | — |
| 8 | Behavior held to its rules: one guarantee, a Layouts formation rendered, every `fn()` asserted, popups closed, nothing the story writes asserted, keyboard reach, bugs reported not locked in | each play would fail if its guarantee broke |
| 9 | Accessibility: no axe exception for the component's own classes; report, then fix with the owner's approval (opacity modifier, never a token) and record the ratios | axe passes in every theme with no exception |
| 10 | Remove what the pages replace (a `Stories` page included), keeping every old guarantee | no old title remains |
| 11 | Sidebar order and links | the five pages in order; links resolve |
| 12 | Verify: Biome, lint, typecheck, both self-checks with `STORYBOOK_URL`, story tests in every theme **twice**, the other stories that render a changed component, a look in the browser | all pass twice |
| 13 | Review against the criteria, then by someone who did not write it; apply and rerun 12 | no criterion fails |
| 14 | Deliver: decisions and component findings in the PR description, never in the decision record unless asked | — |

### 7.1 The pages

| Order | Page | Answers | Changes between its stories |
| --- | --- | --- | --- |
| 1 | `API Reference` | what can I import, pass and style? | — (MDX) |
| 2 | `Playground` | what happens if I change this? | — (one story) |
| 3 | `Layouts` | which formations does it take? | the formation |
| 4 | `Behavior` | what does each formation guarantee? | the guarantee under test |
| 5 | `Usages` | how does a formation read with real content? | the real case |

Every story file of the component sets `'!autodocs'` (`SB-PAGE-02`); titles are `<Layer>/<Component>/<Page>`. A component still on the six-page model (with `Stories`) keeps it until it is migrated; a migration removes `Stories` and moves each value to a Playground control and a Behavior story.

### 7.2 Where a new story goes

| The new story… | Goes to |
| --- | --- |
| lets the reader change texts, values and parts | `Playground`, as another control |
| is an arrangement of the parts and content that serves more than one case | `Layouts` |
| turns one optional part on or off, or swaps the element | a Playground control and a Behavior guarantee |
| shows a value of a look prop, or a state that keeps the parts (`size`, `variant`, `disabled`) | a Playground control and a Behavior story that proves the value; never a layout |
| shows a state that swaps the parts (a skeleton, an error body, empty) | the `state` control of each formation in Layouts and of the Playground, and a Behavior story per formation whose state structure differs (7.6) |
| shows the parts themselves, not a state | `API Reference` (`Anatomy`, hidden CSF) |
| checks something with a `play` | `Behavior`, rendering a Layouts formation |
| carries real text or data | `Usages`, naming the formation it fills |
| only arranges fields for one case (a "Select duration" dialog) | `Usages`, on the `Default` layout |

### 7.3 API Reference

Copy `${CLAUDE_SKILL_DIR}/assets/api-reference.template.mdx` into `api-reference.mdx`, attach it to a hidden `api-reference.stories.tsx` (`'!autodocs'`, `'!dev'`, holding `Anatomy`), and write it by `${CLAUDE_SKILL_DIR}/references/escrita-da-api.md`. It describes the component **as it is** — never against its source (COSS, shadcn, "this workspace changed") — and links to the Playground instead of embedding it (`SB-PAGE-05`).

### 7.4 Writing rules of each page (`SB-PAGE-11`)

| Page | Export name | Description | Content |
| --- | --- | --- | --- |
| `Playground` | `Playground`, only | none; each `argTypes.description` is one line that starts with what it drives (``The `size` of `RecordDialog`.``, ``Text of `AlertTitle`; empty removes the part.``) | the `Default` formation with neutral content |
| `Layouts` | the arrangement, a noun phrase of where things go: `Default`, `InlineProperties`, `RowProperties`, `CollapsibleSections`, `PropertyBarOverBody`, `InPopover`. Never a purpose or domain (`LaunchChecklist`), a component used (`Editor`), a prop value (`Large`), a state (`Loading`, `Disabled`) or a part toggle (`WithoutIcon`, `WithActions`) | two sentences at most: where each part goes, then when to choose it; no case, domain or usage named; `Default` needs none. The `state` control, when present, says ``The structural state of the formation.`` | neutral, one domain for every formation, the Playground's |
| `Behavior` | the guarantee as a present-tense sentence: `ClosesOnTrue`, `NoCancelWithoutCancelLabel`, `SmallSizeNarrowsThePopup`. Never a bare state (`Small`) or a formation name | none, unless the name cannot carry the condition: then one sentence | the formation that exercises the guarantee, with the args it needs |
| `Usages` | the real case, by record or task: `Contacts`, `NewNote`, `Events`, `SelectDuration`. Never a formation name | first sentence: what it creates or shows, with a link to its formation ("…, on the [Row Properties](?path=/story/…) layout: …"); then only what the canvas does not show | real, in the product's language |

### 7.5 Playground, Layouts, Behavior and Usages

- **Playground** (`SB-PAGE-06`): one story named like its node, rendering the `Default` formation; controls for texts, look and state props, the `state` when the component has a structural state, one boolean per optional part and the element switch. A prop with behavior and no look (`submitOnEnter`, `closeOnSelect`) is never a control.
- **Layouts** (`SB-PAGE-10`): `Default` first — the title and description and nothing else in the body; then one story per formation that serves more than one case. Each formation lives in `<component>-layouts.tsx` and goes through `Composed<Component>` (its body as `children`) whenever that expresses it. No `play`; the only control is `state` (7.6). Sizes, variants and states that keep the parts are never layouts.
- **Behavior** (`SB-PAGE-08`): one guarantee per story, rendering a Layouts formation; a harness (reopen, unmount) wraps a formation and never replaces it. Every non-default look value gets a story that proves its contract (`data-*` and the measured effect), and every structural state one story per formation whose state structure differs, so axe covers them in every theme. Every old guarantee kept; every `fn()` asserted.
- **Usages** (`SB-PAGE-09`): one real case per story, linking the formation it fills; a case that only arranges fields fills `Default`. No two usages with the same record and formation; no formation that Layouts lacks.

A modal or portal component (dialog, alert dialog, sheet) frames `Anatomy` in its own iframe, starts its Playground, Layouts and Usages open and queries `screen` in its plays; see the judgment calls in `paginas-do-componente.md`.

### 7.6 States (`SB-PAGE-12`)

Ask of each state: does it change which parts render, or where they sit?

| Answer | Kind | Example | Goes to |
| --- | --- | --- | --- |
| no | look value | `size`, `variant`, `disabled`, a `pending` that disables and shows a spinner | Playground control; Behavior story for each non-default value |
| yes | structural state | a `loading` skeleton that mirrors the parts, an `error` that swaps the body for a message and an action, `empty` | an axis of every formation |

A structural state exists only when the component ships it (a `loading` prop, a `ListRowSkeleton` part); a story never draws a skeleton of its own. Each formation in `<component>-layouts.tsx` takes `state` and builds that state's structure next to it, since the skeleton of a formation mirrors that formation's parts. Layouts keeps one story per formation, with `state` as its only control (`ready` by default), so n formations × m states need no n × m stories. Behavior gets one story per formation whose state structure differs (`LoadingTrailingPropertiesKeepsThreeSlots`); a state built the same way in every formation gets one story, on `Default`.

---

## Example

A `Button` story file in a design system: an explicit `title`, `satisfies Meta`, four states named by `args`, the theme through a decorator, and the icon (non-serializable) exposed through `mapping`. What habit would produce: one "Playground" story whose `argTypes` rewrite the props docgen already infers — not to be confused with the Playground page, whose controls are texts and parts docgen cannot know.

Full case: `${CLAUDE_SKILL_DIR}/references/exemplo.md`. The pages of a component: `Patterns/Records/RecordDialog` in `tc96-parttens`, walked through in `${CLAUDE_SKILL_DIR}/references/paginas-do-componente.md`.

---

## Related

- [Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) — source for each story file
- [Storybook - Páginas de Componente](../../referencias/storybook-paginas-de-componente.md) — source for the pages
- [Storybook - Decorators e Contexto](../../referencias/storybook-decorators-e-contexto.md) — the environment that is not `args`
- [Storybook - Docs e Autodocs](../../referencias/storybook-docs-e-autodocs.md) — the generated page the component pages replace
- `test-fundamentals` — the level and the cases of a story's test
- `storybook-test` — the `play`, the pictures and the network mocks

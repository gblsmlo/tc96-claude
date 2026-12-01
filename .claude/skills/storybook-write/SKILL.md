---
name: storybook-write
description: Write or review Storybook stories and document a design-system component in one `<component>.stories.tsx` whose generated `Doc` page comes from the stories, the docgen props table and the JSDoc of the component. Covers file anatomy, typing with `satisfies`, `args` at the three levels, `argTypes` as an exception, tags (test-only stories are `['!dev', '!autodocs']`), `subcomponents`, JSDoc as the only source of a prop description, and migrating a component off the older multi-page docs, citing `SB-CSF-*`, `SB-CTX-*` and `SB-DOC-*` IDs, with executable self-checks. Use when creating or reviewing a `*.stories.tsx`, documenting a component, writing the JSDoc of its props, or naming the `title` in a design system. Not for the `play` itself (storybook-test) or configuring the project (storybook-setup).
source: "[Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) · [Storybook - Docs e Autodocs](../../referencias/storybook-docs-e-autodocs.md)"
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

> **Sources of this skill:** [Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) for each story file and [Storybook - Docs e Autodocs](../../referencias/storybook-docs-e-autodocs.md) for the generated `Doc` page, with the [Storybook](../../referencias/storybook.md) hub as the router.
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

Then read the project's own rules before writing: its `AGENTS.md` or `CLAUDE.md` (where stories live, how JSDoc is written, the docs page layout), the `storySort` in `.storybook/preview.*`, and one component already documented in the single stories file. **The project's rule wins over this skill's default**; say so when they differ. Do not write to the project's decision record (an architecture doc, an ADR log) unless the user asks for it: the decisions of a docs change go in the PR description. When the user does ask, write in the project's voice and attribute a decision to the owner only when the user said it is one.

The skill's `biome-format` hook runs only when the skill is loaded as a skill; when you read it by hand, run the project's formatter yourself.

---

## When to use

| Task | Steps |
| --- | --- |
| write or review one `*.stories.tsx` | 1 → 6 |
| document a component, or migrate one off the older pages | 7, then 1 → 6 for the file |
| write the JSDoc of a component and its props | 4 and 7 |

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
| 3 | [Storybook - Docs e Autodocs](../../referencias/storybook-docs-e-autodocs.md) when the task documents a component |
| 4 | [Storybook - Decorators e Contexto](../../referencias/storybook-decorators-e-contexto.md) when the story needs an environment |
| 5 | the path note, **if** the story touches routing |

References in this skill:

| File | What for |
| --- | --- |
| `${CLAUDE_SKILL_DIR}/references/anatomia-e-tipagem.md` | the question that decides the file, `satisfies Meta`, `StoryObj<typeof meta>` |
| `${CLAUDE_SKILL_DIR}/references/args-e-docs.md` | `args` at the three levels, `argTypes` as an exception, tags and the docs page |
| `${CLAUDE_SKILL_DIR}/references/estrutura.md` | where the stories file and its support files go |
| `${CLAUDE_SKILL_DIR}/references/autoverificacao.md` | the items of both self-checks |
| `${CLAUDE_SKILL_DIR}/references/antipadroes.md` | the grid, with IDs |
| `${CLAUDE_SKILL_DIR}/references/mapa-de-ids.md` | the `SB-*` by satellite and section |
| `${CLAUDE_SKILL_DIR}/references/exemplo.md` | worked case of one story file |
| `${CLAUDE_SKILL_DIR}/scripts/autoverificar.sh` | story self-check: the mechanical items and the ones that require reading |

---

## Step 1 — The question that decides the file

**Each story is a named state, not a demo** (`SB-CSF-04`) — and what distinguishes two stories is **`args`**. If two stories differ by anything else, either the component has two responsibilities or the environment became `args`.

---

## Step 2 — Anatomy and typing

`satisfies Meta<typeof C>` on the `meta`, `StoryObj<typeof meta>` on the stories (`SB-CSF-02`) — that is what makes the `args` autocomplete exist. When the args are not the component's props, type the meta by that args interface: `satisfies Meta<AlertControls>` and `StoryObj<AlertControls>`. The `Meta`/`StoryObj` import comes from the **framework's package** (`SB-CORE-02`), not from `@storybook/react`.

---

## Step 3 — `args`, and what is **not** `args`

The environment — router, theme, `QueryClient`, session — goes through a **decorator or loader** (`SB-CTX-03`, `SB-CTX-05`), never through `args`. A non-serializable value needs `mapping` to become a control (`SB-CSF-06`).

A variation is composed by **spread**, without mutating `Story.args` (`SB-CSF-05`).

---

## Step 4 — `argTypes` is an exception; the description is JSDoc

If docgen already infers it, `argTypes` is noise (`SB-CSF-08`). A prop's description has **one source** (`SB-DOC-02`): the JSDoc on the component. Never in `argTypes.description`, an MDX table or `parameters.docs.api`. A prop passed through from the base library keeps the base library's description.

JSDoc is required, in English, on every exported component and on every public prop the component declares itself.

---

## Step 5 — Self-check

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/autoverificar.sh" <stories-dir>
```

Write new files with the editor's write tool, not a shell heredoc: an isolated worktree may refuse shell commands that create files.

**Then, start it and look at the sidebar.** A glob that does not match **raises no error** — it gives an empty sidebar (`SB-CFG-02`). Open the component's `Doc` page: empty controls are the symptom of a violated `SB-CSF-04`, and a prop with no description is a missing JSDoc.

---

## Step 6 — Closing

1. **Empty and error states exist, or their absence was decided** (`TS-TIPO-02`) — they are cheap here and expensive in E2E.
2. **If the story became a test**, the handoff is to `storybook-test`.
3. **If the problem is the component**, and not the story, it is `react-review`.
4. **Run the project's gate** (lint, typecheck, the story tests in every theme project) and report what ran.

---

## Step 7 — Document a component

The contract, decided by the project owner on 2026-12-01: a component (Primitives and Patterns) or a block (Blocks) is documented in **one** `<component>.stories.tsx`, titled `<Layer>/<Component>`. Its `Doc` page is generated by autodocs from the stories, the docgen props table and the JSDoc of the component. The reader is an AI agent that assembles from what it reads, so nothing a reader needs lives only in hand-written MDX. Files: `${CLAUDE_SKILL_DIR}/references/estrutura.md`.

1. **Read first.** The project's rules (`AGENTS.md`, the component-docs page), the component, and the closest component already documented in one file (for example `Primitives/Alert` in `tc96-parttens`). Name every part of the component before writing.
2. **JSDoc on the component and its props.** In English, on every exported component (parts included) and on every public prop the component declares itself. It is the only source of a prop's description (`SB-DOC-02`): never repeat it in `argTypes.description`, an MDX table or `parameters.docs.api`. A prop passed through from the base library keeps the base library's description. Check the docgen reads the component's package.
3. **One stories file.** `<component>.stories.tsx` with an explicit `title: '<Layer>/<Component>'`, `component` set on the meta and `satisfies Meta<typeof Component>`. Put layout helpers, value lists and width decorators in support files next to it (`<component>-variants.ts`, `<component>-frame.tsx`), not in the stories file.
4. **Subcomponents.** List every other part in `subcomponents` (`{ AlertAction, AlertDescription, AlertTitle }`) so the `Doc` page documents each one.
5. **Stories are states named by `args`, the default state first.** The first story is the default state and the `Doc` page shows it as the primary. Each other story is one state a reader may need (a variant, a size, a part), never a demo. A primitive has no product-domain story: no real record, no domain text.
6. **Test-only stories.** A story that exists only to run a `play` (a guarantee, a keyboard path, a measured effect) sets `tags: ['!dev', '!autodocs']`: it leaves the sidebar and the `Doc` page and is still run by the test runner and axe.
7. **Migrating a component off the older pages.** The five pages (API Reference MDX, Playground, Layouts, Behavior, Usages) and the six-page model with `Variants`/`Stories` are not formats to write. When a component still has them: move its stories into the single file; keep every old `play` as a test-only story (step 6); turn the prop descriptions of its MDX tables into JSDoc (step 2); remove the old page files. Before removing, list the guarantees the old `play`s covered and confirm each one still has a `play`.
8. **Verify.** Biome, lint and typecheck; `autoverificar.sh`; the story tests in every theme project, with axe; then open the `Doc` page: the props table is filled, every public prop has a description, each part in `subcomponents` has its heading. The project's gate is the last word.

---

## Example

A `Button` story file in a design system: an explicit `title`, `satisfies Meta`, four states named by `args`, the theme through a decorator, and the icon (non-serializable) exposed through `mapping`. What habit would produce: one catch-all story whose `argTypes` rewrite the props docgen already infers.

Full case: `${CLAUDE_SKILL_DIR}/references/exemplo.md`. The reference files of a documented component: `apps/storybook/src/primitives/alert/` in `tc96-parttens`.

---

## Related

- [Storybook - Stories e Args](../../referencias/storybook-stories-e-args.md) — source for each story file
- [Storybook - Docs e Autodocs](../../referencias/storybook-docs-e-autodocs.md) — the generated `Doc` page, the JSDoc source and the tags
- [Storybook - Decorators e Contexto](../../referencias/storybook-decorators-e-contexto.md) — the environment that is not `args`
- `storybook-setup` · `storybook-test` — the sibling skills

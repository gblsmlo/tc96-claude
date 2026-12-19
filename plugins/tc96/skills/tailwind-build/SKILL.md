---
name: tailwind-build
description: Writes the Tailwind classes of a component, screen or variant: tokens, cva variants, states, accessibility, cn. Install and tokens are tailwind-setup; auditing existing markup is tailwind-review.
docs:
  - /tailwindlabs/tailwindcss.com
  - /dcastil/tailwind-merge
  - /joe-bell/cva
  - docs/tailwindcss-utilities-and-variants.md
  - docs/tailwindcss-components-and-composition.md
tags:
  - skill
  - tailwindcss
  - frontend
  - design-system
rules:
  - REACT-ARCH
  - REACT-REF
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# tailwind-build

Write the Tailwind classes of a new component, screen or variant for the project's Tailwind line, from the tokens it declares, and prove them with a self-check script and a render. Every defect this skill prevents compiles, so the build proves nothing (`TW-CORE-04`).

## References

Rule text by ID: `grep -h 'TW-COMP-03' references/rules.md` (a family: `'TW-A11Y-'`). Never load `rules.md` or a `docs/` note whole; the Source column of a rule names the section that holds its why. The notes were verified on 2026-10-02 against `tailwindcss` 4.3.3, `tailwind-merge` 3.7.0 and `class-variance-authority` 0.7.1: query Context7 only for a newer version or a utility the notes do not cover.

| File | Holds | Read at |
| --- | --- | --- |
| `scripts/discover-line.sh` | the Tailwind line, the integration and the entry stylesheet | step 1 |
| [deciding-value-and-style.md](references/deciding-value-and-style.md) | the trees: runtime value, token, arbitrary value, variant | step 2 |
| [states-and-responsiveness.md](references/states-and-responsiveness.md) | states, breakpoints, container queries, the accessibility minimum | step 3 |
| [composition.md](references/composition.md) | join versus merge, `cn`, cva, `extendTailwindMerge` | step 4 |
| `scripts/self-check.sh` | the mechanical checks over what you wrote | step 5 |
| [self-check.md](references/self-check.md) | the checks, and the ones that need reading | step 5 |
| [rules.md](references/rules.md) | every `TW-*` rule, by ID | any step, by grep |
| [example.md](references/example.md) | one worked component | on doubt |
| [antipatterns.md](references/antipatterns.md) | each antipattern with its rule ID | on doubt |
| [utilities and variants](docs/tailwindcss-utilities-and-variants.md), [components and composition](docs/tailwindcss-components-and-composition.md) | the why behind the rules | the section a rule names |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `bg-(--x)` valid?") | Answer from the rule with its ID. Write nothing. |
| Installing Tailwind, a token that does not exist yet, dark-mode wiring | `tailwind-setup`. |
| Auditing markup that exists | `tailwind-review`. |
| `LINE: 3` | Write v3 names; cite only `TW-SRC-*`, `TW-UTIL-01`, `TW-A11Y-*`, `TW-COMP-*`. |
| A token the component needs is missing and will repeat | Create it first in `tailwind-setup` (`TW-UTIL-03`). |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Read the line and the tokens.** Run the script before the first class and read the `LINE` and `->` lines:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/discover-line.sh" | grep -e LINE -e '->'
   ```

   Open the entry stylesheet and list what `@theme` declares. The component speaks in those names: `bg-primary text-primary-foreground`, never `bg-zinc-900 text-white` (`TW-THEME-11`, `TW-THEME-12`).
2. **Decide each value and style** with deciding-value-and-style.md. The four rules that fail most:
   - Never build a class name by interpolation: `` `bg-${tone}-100` `` is never generated, and sometimes "works" because another file writes it literally. Map each value to a complete string (`TW-SRC-01`, `TW-SRC-02`).
   - A runtime-only value goes in a CSS variable in `style`, read as `bg-(--x)`; a static value in `style` never (`TW-UTIL-05`).
   - A value a token has uses the token's utility, never an arbitrary duplicate (`TW-THEME-04`).
   - A design variation (intent, size) is a cva/tv variant with `VariantProps`, not `className` (`TW-COMP-06`).
3. **Set states, layout and accessibility** with states-and-responsiveness.md. Minimum on every component:
   - Mobile is unprefixed and prefixes override upward (`TW-VAR-01`); a component used at several widths answers to `@container` (`TW-VAR-03`).
   - State already in `aria-*` or `data-*` is styled from the attribute (`TW-VAR-06`).
   - A removed outline gets a `focus-visible:` replacement (`TW-A11Y-01`, `TW-A11Y-02`); an icon-only control has a name (`TW-A11Y-03`); animation sits behind `motion-safe:` or `motion-reduce:` (`TW-A11Y-05`); nothing is reachable only through `hover:` (`TW-A11Y-08`); color never carries meaning alone.
4. **Compose** with composition.md. Internal conditionals emit one class per property, joined without merge (`TW-UTIL-01`, `TW-COMP-02`): `cn(compact ? 'p-2' : 'p-4')`, never `cn('p-4', compact && 'p-2')`. An external `className` goes through `cn`, last (`TW-COMP-03`). A custom non-color token is registered in `extendTailwindMerge` (`TW-COMP-04`).
5. **Self-check and render.**

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" <file-or-dir>
   ```

   Fix every `✗`, then read the "reading" items of self-check.md. Render light and dark (a story or the screen). When you cannot, say so under "Not verified".

## Report

Deliver the code, the rule IDs that shaped it, and "Not verified": the render in light and dark when it did not run, and contrast.

---
name: tailwind-review
description: Reviews existing Tailwind CSS config and markup with probes, reporting TW-* findings by severity. Writing classes is tailwind-build; a configuration fix is tailwind-setup; the React inside is react-review.
docs:
  - /tailwindlabs/tailwindcss.com
  - /websites/v3_tailwindcss
  - /dcastil/tailwind-merge
  - docs/tailwindcss.md
tags:
  - skill
  - tailwindcss
  - frontend
  - code-review
rules:
  - REACT-ARCH
  - REACT-REF
---

# tailwind-review

Audit the Tailwind that already exists in a PR, a component, a directory or a repository: run the probes, read what no probe reads, and report each finding with its `TW-*` rule and a severity.

## References

Rule text by ID: `grep -h 'TW-SRC-01' references/rules.md` (a family: `'TW-A11Y-'`). That is enough to cite; never load `rules.md` or the hub note whole. The rules were verified on 2026-10-02 against `tailwindcss` 4.3.3: a finding that says "removed", "renamed" or "behaves differently" on a newer version needs a Context7 check (`/tailwindlabs/tailwindcss.com`, topic `upgrade guide`).

| File | Holds | Read at |
| --- | --- | --- |
| `scripts/probes.sh` | probes S1 to S11, each printing the rule ID next to a hit | step 1 |
| [probes.md](references/probes.md) | what each probe looks for and its false positives | step 1 |
| [scan-order.md](references/scan-order.md) | the levels to scan, in the order that fails most | step 2 |
| [severity-and-report.md](references/severity-and-report.md) | the severity criteria, the report shape | steps 3 and 4 |
| [rules.md](references/rules.md) | every `TW-*` rule; its end lists the four pairs that look like aliases (`TW-THEME-04`/`TW-UTIL-03`, `TW-SRC-02`/`TW-COMP-06`, `TW-UTIL-01`/`TW-COMP-02`, `TW-MIG-03`/`TW-A11Y-01`): cite each by its own ID | any step, by grep |
| [example-audit.md](references/example-audit.md) | one whole audit | on doubt |
| [antipatterns.md](references/antipatterns.md) | each antipattern with its rule ID | on doubt |
| [tailwindcss.md](docs/tailwindcss.md) | the hub note: the why behind the rules | the section a rule names |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only | Answer from the rule with its ID. Review nothing. |
| Writing classes | `tailwind-build`. |
| A configuration fix | `tailwind-setup`. |
| The React inside the component | `react-review`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Probe before reading.**

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" <src-dir> <project-root>
   ```

   In a PR, read only the diff's files but run S1 on the whole project. Three stops in S1:

   | S1 shows | Then |
   | --- | --- |
   | `LINE: 3` | only `TW-SRC-01/02`, `TW-UTIL-01`, `TW-A11Y-*`, `TW-COMP-*` are findings; the rest goes to a separate "if you migrate" list |
   | `LINE: MIXED` | the half-finished migration is the first finding |
   | a `tailwind.config` nothing loads | Blocking (`TW-CFG-08`); "arbitrary" colors may be workarounds for it, not separate findings |
2. **Read what no probe reads.** Icon-only controls without a name (`TW-A11Y-03`); `sm:` meant as "mobile" (`TW-VAR-01`); content reachable only on `hover:` (`TW-A11Y-08`); design variation passed through `className` at call sites (`TW-COMP-06`); a real list with `list-none` and no `role="list"` (`TW-A11Y-07`). For anything else, scan in the order of scan-order.md.
3. **Classify** each finding with severity-and-report.md § Classification, and drop what its § The cut lists as not a finding.
4. **Report** in the shape of severity-and-report.md § The finding format, ordered as its § Closing says.

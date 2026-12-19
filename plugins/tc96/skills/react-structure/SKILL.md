---
name: react-structure
description: Decides where React code lives and who may import whom in a feature-based architecture, citing REACT-ARCH-*, with import probes and a staged migration. Not for a component interior (react-developer, react-review) or audits (react-audit).
docs:
  - /reactjs/react.dev
  - https://biomejs.dev
  - ../../docs/react/react-feature-folder.md
  - ../../docs/architecture/feature-architecture.md
  - ../../docs/react/architecture-in-react.md
tags:
  - skill
  - react
  - architecture
rules:
  - REACT-ARCH
---

# react-structure

Decide where a file lives and who may import it, scan imports in the order that fails most, and configure or migrate a repository's folders, aliases and boundary checks. The skill holds neither rule text nor lint configuration: [React feature folder](../../docs/react/react-feature-folder.md) wins for the `REACT-ARCH-*` rules, [Feature Architecture](../../docs/architecture/feature-architecture.md) for the tree (§ 8.2), the checks and the migration (§ 13) and the skill contract (§ 15), and [Architecture in React](../../docs/react/architecture-in-react.md) routes the other decision axes. Before imposing the structure, check Feature Architecture § 14 ("When not to use it"): a single-domain app does not need vertical slices. In a PR this skill runs before `react-review`, because moving a file can erase an interior finding.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [React feature folder](../../docs/react/react-feature-folder.md) § 4 · [Feature Architecture](../../docs/architecture/feature-architecture.md) § 8.2 | layers, dependency direction, `REACT-ARCH-*` and severity | always |
| [Feature Architecture](../../docs/architecture/feature-architecture.md) § 8.2 · [React feature folder](../../docs/react/react-feature-folder.md) § 2, § 5 | the client tree, the barrel, the route that composes | creating a feature |
| [Feature Architecture](../../docs/architecture/feature-architecture.md) § 13, "Adopting it in an existing repository" | migration, with `REACT-ARCH-08` | moving code, step 6 |
| [React feature folder](../../docs/react/react-feature-folder.md) § 3, § 7 · [Feature Architecture](../../docs/architecture/feature-architecture.md) § 13, "Inside a React client" | aliases, antipatterns; what the lint covers | step 3, step 6 |
| [Architecture in React](../../docs/react/architecture-in-react.md) § 2 | a decision that is not physical structure | on demand |
| [placement-tree.md](references/placement-tree.md) | five questions, the tree, import × duplicate × extract | steps 1, 2 |
| [import-scan.md](references/import-scan.md) | scan order, blind spots, format | step 3 |
| [id-map.md](references/id-map.md) | ID, severity, who enforces it, section | step 4 |
| [example-structure-review.md](references/example-structure-review.md) | a PR that extracts formatting into `libs/` and creates a "billing" feature: the feature came from a screen (`REACT-ARCH-01`), which erases two interior findings; one file carries both `REACT-ARCH-06` and `REACT-ARCH-08`; the missing `biome.json` closes the report as the highest-return item | step 4, for the shape |
| `scripts/import-probes.sh`, `scripts/generate-id-map.sh` | the eight probes of step 3 | step 3 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

Never invent a layer without recording it in the note.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| How do I write this component or Hook? | `react-developer`. |
| Is this existing component correct? | `react-review`. |
| A form | `react-form`. |
| How do I define this route or load its data? | `tanstack-router`. |
| Workspace, monorepo aliases, lockfile | `bun-workspace`. |
| The `api/` file's freshness policy | `tanstack-query`; its placement stays here. |
| A lint rule missing from Feature Architecture § 13 | Unverified: check the Biome documentation and update the note, not this skill. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

The skills compose in pairs. Creating a feature: this one decides the structure, `react-developer` writes inside it. Extracting to shared: this one picks the destination (`REACT-ARCH-08`), `react-developer` writes the module. Reviewing a PR: this one covers the boundary, `react-review` the interior, and the structural finding comes first.

## Steps

| Task | Run |
| --- | --- |
| create a feature | steps 1, 2, 5 |
| place a new file, extract shared code | steps 2, 5 |
| review structure and imports (PR, folder, repo) | steps 3, 4 |
| configure a repo from scratch, or migrate | step 6 |

A placement finding comes from the step 3 scan; step 2 decides where new things go, it does not audit what is placed.

### 1. Five questions before creating a feature

In writing, one sentence each, before the first `mkdir` (Feature Architecture § 15): is it a domain? does it exist already? is the data remote? is this public? who will import it? Stalled answers and the "capability born shared" exception: [placement-tree.md](references/placement-tree.md).

If question 1 has no clear answer, stop: the capability is undefined, and structuring now draws the wrong boundary (Feature Architecture § 14).

### 2. The placement tree

Walk [placement-tree.md](references/placement-tree.md). Two questions decide it: does it know product vocabulary? and, if so, how many capabilities consume it? `REACT-ARCH-08` answers when to create a shared module, not whether I may import; importing, duplicating and extracting are three moves, and § 4 breaks the tie.

### 3. Scan imports, in the order that fails most

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/import-probes.sh" <target>
```

Probe 0 is enforcement and runs first. Without the import check of Feature Architecture § 13 every finding below returns next PR, so the missing gate is the first finding.

Then: inverted direction (`REACT-ARCH-06`, `-07`) → deep import (`-05`) → own alias (`-04`) → barrel (`-02`, `-03`) → bloated route (`-09`) → placement (`-01`, `-08`) → convention (`-11`, `-12`). False positives and blind spots: [import-scan.md](references/import-scan.md). If the layer is wrong, do not review its imports.

### 4. Report

Severity comes from [id-map.md](references/id-map.md), the normative § 4 column. Do not reclassify. Dependency direction beats aesthetics (Feature Architecture § 15, invariant 2).

```
`RULE-ID` — file:line
<what is wrong, one sentence>
Fix: <concrete change>
See React feature folder § <section>.
```

An ID in § 4 → finding. An antipattern in § 7 without ID → cite the section. Neither → "Suggestions (no rule)". Never invent a `REACT-ARCH-*`. Close by naming the IDs the lint would already catch if switched on: the *Enforced by* column shows which depend on human review and will return.

### 5. Self-check before delivering

Run the self-check of React feature folder § 8: barrel, dependency direction, `queryKey` invalidation, co-located test, naming. It does not check aliases; if you touched `paths`, check all three config files by hand. Then:

1. Did a new feature come from a screen instead of a capability?
2. Was anything moved to shared with fewer than three consumers?
3. Is a reported rule lint-verifiable but switched off? Then the real finding is the missing configuration.

The repository's import check passes (`bun lint`, or `biome check src` on Biome; Feature Architecture § 13), or the work is not done. Without that configuration or installed dependencies, say it is not runnable and report the missing configuration first. Unverifiable is reported as unverified, never as approved.

### 6. Configure or migrate a repository

One PR per step, app green at each (Feature Architecture § 13, "Adopting it"): aliases → extract the genuinely generic → migrate one whole feature → barrels → the cycle check → the path rules per layer → `features/core/` only when `REACT-ARCH-08` fires.

Where migrations break (React feature folder § 3; Feature Architecture § 13):

- aliases must exist in all three of `tsconfig.json`, `vite.config.ts`, `vitest.config.ts`, or it "works in the build, breaks in the test" (probe 0 measures it);
- a layer addressed through its barrel needs a `paths` entry without a wildcard;
- Biome `overrides` is first-match-wins: a top-level rule is replaced inside an override, not merged.

## Related skills

| Layer | Skill |
| --- | --- |
| component interior: write · review | `react-developer` · `react-review` |
| routing · remote data and `queryKey` | `tanstack-router` · `tanstack-query` |
| workspace, monorepo aliases, lockfile | `bun-workspace` |

# FSD rule IDs

Stable IDs for the Feature-Sliced Design v2.1 rules, used by `fsd-build`, `fsd-review` and `fsd-audit`, and printed by the probe script (`.claude/skills/fsd-review/scripts/fsd_probes.py`). Each ID points to its section in [feature-sliced-design.md](feature-sliced-design.md) or in a reference. The source text is authoritative; this file only names the rules.

**Severity** is fixed per rule:
- **blocker:** breaks the architecture.
- **major:** erodes a boundary.
- **minor:** a smell or a naming issue.
- **info:** a decision to record, not a defect.

**Detection** says how the rule is checked:
- **probe:** the script finds it.
- **lead:** the script points at candidates to read.
- **read:** only reading the code finds it.

## Imports

| ID | Rule | Severity | Detection | Source |
|---|---|---|---|---|
| `FSD-IMP-01` | A module imports only from layers strictly below it (`app → pages → widgets → features → entities → shared`). | blocker | probe | §1 The import rule, §4-1 |
| `FSD-IMP-02` | No imports between two slices of the same layer, except entities through `@x` (`FSD-X-01`). Features and widgets use strategies A–D. | blocker | probe | §4-3, §7 |
| `FSD-API-01` | Other modules import a slice only through its public API (`index.ts`, or an environment entry such as `index.server.ts`), never its internal files. | major | probe | §4-2 |
| `FSD-API-02` | Shared has no top-level `shared/index.ts`. Each segment has its own public API, or each folder inside a segment has one, and imports do not go past that boundary. | major | probe | §4-2 Shared layer |
| `FSD-API-03` | Every slice in pages, widgets, features and entities has a public API file. | major | probe | §4-2 |
| `FSD-X-01` | The `@x` notation is used only in entities (`entities/A/@x/B` read by entity `B`), and only when merging the two boundaries is impossible. | major | probe | §6, §7 Entities, `references/cross-import-patterns.md` |

## Placement and extraction

| ID | Rule | Severity | Detection | Source |
|---|---|---|---|---|
| `FSD-PLACE-01` | Code starts in `pages/`. It is extracted to a lower layer only when all three conditions of the extraction rule hold: used in several places now, a reason to change of its own, a focused responsibility. | major | read | §1 The extraction rule, §2, §5-1 |
| `FSD-PLACE-02` | A feature or entity with zero or one consumer is merged into its consumer (Steiger `insignificant-slice`). Pages, and slices used only from `app/`, may have a single reference. | major | probe (usage) | §2 Step 1, §5-4, §6 |
| `FSD-SHARED-01` | `shared/` holds no business logic, meaning a rule the product enforces on its own data. Business-themed UI, UI logic, CRUD and transport types are allowed. | major | lead, read | §2 Step 2, §4-5, §9 |
| `FSD-ENT-01` | No premature entities. CRUD goes to `shared/api`, auth data goes to `shared/auth` or `shared/api`, and there is no `user` entity just for auth. | major | read | §5-2, §6, `references/excessive-entities.md` |
| `FSD-ENT-02` | Entity UI is imported only from higher layers, never from another entity. | major | probe (as `FSD-IMP-02`) | §6 |

## Structure

| ID | Rule | Severity | Detection | Source |
|---|---|---|---|---|
| `FSD-LAYER-01` | No empty layer folders created "just in case". | minor | probe | §1 The six layers, §5-3 |
| `FSD-LAYER-02` | The `widgets/` layer is discouraged. An existing one stays valid; new code goes to pages, features, shared or app. | info | probe | §1 callout, `references/layer-structure.md` |
| `FSD-LAYER-03` | The `processes/` layer is deprecated in v2.1. | major | probe | §1 Note, `references/migration-guide.md` |
| `FSD-SLICE-01` | No god slices: a slice with too broad a responsibility is split into focused slices. | major | read | §6 |
| `FSD-SLICE-02` | A layer with too many slices is merged or grouped (Steiger `excessive-slicing`). A slice group has no segments and no public API. | minor | probe (usage) | §5-4, §8, `references/layer-structure.md` Slice groups |
| `FSD-SEG-01` | App and Shared have segments only, no slices. The other layers have slices first, then segments. | major | lead | §8 Layer structure rules |
| `FSD-NAME-01` | File names describe the domain, not the technical role: no `types.ts`, `utils.ts` or `helpers.ts`. | minor | probe | §4-4, §8 File naming |
| `FSD-ASSET-01` | No top-level `assets/` segment. Assets live next to the code that uses them; global styles and fonts go to `app/`. | minor | probe | §6, `references/asset-handling.md` |

## Documented exceptions

A rule may be broken on purpose (§4, §7 Strictness). Record the reason on the line, or on the line above, with this marker:

```ts
// fsd-allow FSD-IMP-02: checkout reads the cart total until the cart entity exists (ADR-0007)
import { cartTotal } from '@/features/cart'
```

The probe then reports the finding as `info` (documented), not at its normal severity. A marker with no reason after the colon does not count.

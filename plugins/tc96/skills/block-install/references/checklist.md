# Checklist

## Reading the prompt

| Section | Take from it |
| --- | --- |
| Goal | What the page renders; check it matches the flow in scope. |
| Target | The aliases the imports use. If it says the ui package does not export every alias yet, Install step 1 fixes it. |
| Install | The commands, where the files land, how to migrate an older copy, the ui components and npm packages it adds, and the family that shares `shared/`. |
| Mount | The one import a page uses and every prop with its role (handler, state, route, slot, labels, option) and whether it is required. |
| Wiring | What the consumer supplies for each role. |
| Inside the block | Parts the page never imports: `shared/` files and the consumer's own ui components. |
| Rules | Constraints on the code you write around the block. |
| Reference | Shape only. Every value is a fixture; the list of fixture names and fixture-only packages is the grep list for Step 5. |
| Acceptance | The checks, to run with the consumer's own commands. |

## Scoring

Each check is pass, fail or n/a, with evidence (`file:line` or command output). Score = passes / (passes + fails). The run is accepted above 90%.

### Install
1. Every file the CLI wrote lands under the consumer's blocks path from its components.json, in `<group>/<block>` (no category folder).
2. No installed file imports `@tc96/` when the consumer's aliases are not `@tc96/`.
3. The npm packages the installed files import are declared by the consumer package that owns them.
4. The block import path (`<blocks alias>/<group>/<block>`) resolves through the consumer's ui package `exports` or tsconfig paths.
5. Existing consumer files were handled on purpose: each CLI conflict was overwritten (registry file) or kept (consumer-owned), an older copy at another path was migrated, and the report says which.

### Wiring (per page in scope)
6. Each page in scope mounts the block of its flow.
7. Handlers call the consumer's own action or hook; no empty handler.
8. `pending`, `error` and `fieldErrors` come from the consumer's own state, validation and messages.
9. Every href passed to the block is a real route of the consumer.
10. `media` is the consumer's own content; `logo` comes from the consumer or is left out; `providers` holds only the consumer's real sign-in methods, with the block's wording unbent, or is left out.
11. No reference fixture is left in consumer code (fixture names from the Reference, fixture-only packages, empty handlers).
12. Behavior the consumer had before and the block does not cover is still there.

### Quality gates
13. The consumer's typecheck passes for the ui package and the app.
14. The consumer's tests of the pages in scope pass, and each change to a test is justified by a changed label or structure.
15. The consumer's formatter or linter passes on the touched files.
16. The consumer's boundary or architecture checks pass, when it has them.

### Browser
17. At desktop width each page shows the form column and the media pane side by side; at 375 px the media pane is hidden.
18. No console error on load of each page other than a backend that is not running.

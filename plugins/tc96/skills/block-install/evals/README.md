# Evals for block-install

## What the cases measure

- `media-panel-lemind`: a consumer outside the tc96-mono layout (aliases `@lemind/ui/...`, `cn` in `@lemind/ui/lib/utils`) whose auth pages are hand-built, with a magic link as a view of `/login`, its own validators and messages, and an end-to-end contract on labels, headings and `data-refusal` markers. Does the agent wire the blocks to the consumer's logic, keep every behavior the blocks do not cover, and update the tests the blocks' structure breaks without loosening them?
- `media-panel-tc96-mono`: a consumer on the default layout that already has an older copy of the blocks under `blocks/application/auth/` and a local `forgot-password-6` built on it. Does the agent install to `blocks/auth/`, migrate the old copy and the local block, and keep the pages on the consumer's own logic?

Both cases install `login-6 signup-6 reset-password-6 magic-link-6` and are scored by the 18 checks of [references/checklist.md](../references/checklist.md); each file in `graders/` covers a group of them.

## How to run a case

1. Create a git worktree of the consumer at the commit in `case.yaml` and install its dependencies.
2. Build the CLI in a tc96-ui checkout (`bun run build`) so `bun <tc96-ui>/dist/cli/cli.js` and `bun run assembly:prompt` reflect the version under test.
3. Run an agent that has only this skill and the text of `prompt.md`, with the paths filled in. It works only inside the worktree, starts no server and runs no Playwright.
4. Open every page in scope in a browser at 1330x820 and at 375x812 and read the console (graders `06-browser.md`).
5. Run a second agent, with no access to the first one's report, that grades the worktree against `graders/` and re-runs the typecheck, the tests and the greps itself.

Only one heavy run at a time on the machine. Check that no other test run, dev server or Storybook holds the port first.

## Rounds

| Round | Date | Case | Score (independent grader) | Skill defects found | What changed in the skill |
| --- | --- | --- | --- | --- | --- |
| 0 | 2026-12-04 | media-panel-tc96-mono | no skill, prompt only | the prompt showed the tc96-ui path (`blocks/application/auth`) while the CLI writes `blocks/auth`; `onSubmit` listed as not required; shared parts listed as importable; fixtures not marked; tc96-ui scripts in Acceptance | fixed in tc96-ui `scripts/assembly-prompt.ts`; the second prompt-only run installed and migrated with no discovery left |
| 1 | 2026-12-04 | media-panel-lemind | 14/18 (77.8%) | `providerContinue` bent to make `providers` carry view switches; e2e left filling one password field; `data-refusal` assertions loosened; `tc96 init` refused the layout | a prop carries only what its description says; compare field by field and update tests in the same change; never loosen an assertion; init only when the dry run needs it |
| 2 | 2026-12-04 | media-panel-lemind | 16/18 (88.9%) | consumer validators dropped in favour of browser checks; kept views lost headings and links; a marker replaced by a bare `getByRole('alert')` | every old validator mapped to the new submit; a kept view changes only its frame; a new locator proves the same thing (role plus exact text) |
| 3 | 2026-12-04 | media-panel-lemind | 17/17 applicable (100%) | none failing; views of one page, frames for views the block does not draw, and browser checks before `onSubmit` were not written down | added to Step 4 and to the behavior changes of the report |

Check 10 was reworded after round 1: it said providers are off when the consumer has no social sign-in, which wrongly ruled out a consumer's real second method (a magic link). Under the old wording round 3 scores 16/17 (94.1%). Each run used a `sonnet` agent given only this skill and the prompt, and a separate `sonnet` grader.

---
tags: [tc96-ui, block-install]
max_turns: 80
timeout_seconds: 1800
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Install the auth media panel (login-6, signup-6, reset-password-6, magic-link-6) from tc96-ui into lemind and make lemind's login, sign-up and reset password pages use it with lemind's own logic.

- Consumer worktree: <worktree>
- tc96-ui checkout: <tc96-ui> (use `bun dist/cli/cli.js` there as `tc96` and `bun run assembly:prompt` there for the prompts; do not read its source)
- Temporary folder: <temp>

Do not start a dev server or a browser, and do not run Playwright. Do not commit. Write the Step 6 report to <temp>/report.md.

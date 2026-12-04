# Install landed where the consumer imports it

Checks 1 to 5 of the checklist.

Pass when:
- Every installed file is under `packages/ui/src/blocks/auth/{login-6,signup-6,reset-password-6,magic-link-6,shared}` (no `application/` folder).
- `grep -rn "@tc96/" packages/ui/src/blocks/auth` is empty when the consumer's aliases are not `@tc96/`.
- Every npm package the installed files import is declared by the ui package (a catalog entry counts).
- `<blocks alias>/auth/<block>` resolves through the ui package `exports`.
- The report says how each CLI conflict and each older copy was handled.

Fail when:
- Files sit under a category folder, or two copies of a block exist.
- An installed file imports a package the consumer does not declare.

For this case also:
- The local `forgot-password-6` lives in `packages/ui/src/blocks/auth/forgot-password-6/` and compiles against the new `shared/`.
- `grep -rn "blocks/application" apps packages docs AGENTS.md` is empty, and `packages/ui/src/blocks/application/` no longer exists.

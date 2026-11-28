# Example — reviewing a client app change

A pull request in `apps/admin` implements "an admin cancels a contract, giving a reason". The diff:

```
apps/admin/src/features/cancel-contract/index.ts
apps/admin/src/features/cancel-contract/cancel-dialog.tsx
apps/admin/src/features/cancel-contract/use-cancel.ts
apps/admin/src/routes/contracts/$id.tsx
```

## Step 1 — The app

`apps/admin` depends on `react` and `vite`: a client. Its capability folders: `core`, `contracts`, `billing`. Core has `contracts` and `billing`.

## Step 3 — Probe

```
$ python3 -I .claude/skills/arch-monorepo/scripts/arch_probes.py --root . --app apps/admin
...
== findings
critical	ARCH-12	apps/admin/src/features/cancel-contract/cancel-dialog.tsx:4	client imports runtime from the capability '@acme/core-contracts': only types, or the values of its isomorphic contract entry
critical	ARCH-APP-06	apps/admin/src/features/cancel-contract/use-cancel.ts:6	2 API clients in @acme/admin: keep one
critical	ARCH-APP-06	apps/admin/src/features/core/api/api-client.ts:5	2 API clients in @acme/admin: keep one
info	ARCH-01	apps/admin/src/features/cancel-contract	'cancel-contract' has no capability in core: an app-only concern, a capability not yet extracted, or a folder per feature (ARCH-02)
```

Then `react-structure`'s import probes on `apps/admin/src`, for the interior.

## Reading what the probe cannot decide

- The `info` on `cancel-contract`: the folder holds one dialog and one hook that act on contracts. It is a folder per feature, so it is a finding, not an app-only concern. **`ARCH-02` (critical)**, and it erases the question of where its barrel goes: the barrel will be `features/contracts/index.ts`.
- `cancel-dialog.tsx:4` imports `canCancel` and `cancelContractBody` from the domain's main entry (`@acme/core-contracts`): the rule to disable the button, the schema to validate the form. The main entry is type-only from a client, so that is `ARCH-12`, whether or not the domain is pure today. The schema alone could come from the isomorphic contract entry (`@acme/core-contracts/contract`), since that entry reaches only Zod. But this form asks for a reason with messages for the person, so it writes its own schema (`BFF-05`). The rule stays on the server: the button shows what the API returns about the contract (`BFF-06`).
- `use-cancel.ts:6` builds `treaty<App>(import.meta.env.VITE_API_URL)` because "the shared one was not exported". The fix is the import, not a second client.
- `routes/contracts/$id.tsx` holds `useState` for the dialog's open state: `REACT-ARCH-09`, `react-structure`'s.

## Report

```
`ARCH-02` — apps/admin/src/features/cancel-contract/
A folder named after the feature: it will never close, and the next feature on contracts has no home.
Fix: move cancel-dialog.tsx to features/contracts/components/cancel-contract-dialog.tsx and use-cancel.ts to features/contracts/api/contracts-mutations.ts; export CancelContractDialog from features/contracts/index.ts.
See Feature Architecture § 2.

`ARCH-12` — apps/admin/src/features/cancel-contract/cancel-dialog.tsx:4
The client imports values (a rule and a schema) from the domain's main entry, so the domain's runtime ships to the browser and the next server-only import in it follows.
Fix: write the form schema in features/contracts/forms/cancel-contract-form.ts, import the body type with `import type { CancelContractBody } from '@acme/core-contracts/contract'`, and show the button from what the API answers about the contract.
See Feature Architecture § 8.2.

`ARCH-APP-06` — apps/admin/src/features/cancel-contract/use-cancel.ts:6
A second API client.
Fix: import { api } from '@features/core'.
See Feature Architecture § 8.2.

`REACT-ARCH-09` — apps/admin/src/routes/contracts/$id.tsx:12
The route holds the dialog's state (react-structure).
```

Order: the structural finding (`ARCH-02`) first, because moving the files changes every path below it; then the boundary (`ARCH-12`), then the duplicate client, then the interior rule that belongs to `react-structure`.

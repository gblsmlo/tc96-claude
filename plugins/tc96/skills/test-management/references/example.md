---
description: A tree for Login, Authentication, Members and Workspaces, a worked audit and an anti-pattern with its correction.
---

# Example: Authentication, Workspaces and Members

Illustrative. The origins (`AC-…`) and the test paths are made up to show the shape, not taken from a real project.

## The tree

```
Authentication
├── Login
├── Password reset
└── Session
Workspaces
├── Create a workspace
├── Switch workspace
└── Isolation
Members
├── Invite a member
├── Change a role
└── Remove a member
```

- Three areas, each a capability. `Isolation` is a feature of Workspaces because the rule "another workspace's data stays unreachable" crosses every other feature, and one place owns it.
- Only the features with a table below are written out. The others follow the same shape.

## Happy path, error, limit

### Authentication · Login

Origin: story `AC-LOGIN`

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| AUTH-LOGIN-01 | Valid credentials open a session that reads back as the signed-in person | AC-LOGIN-1 | automated | integration | critical | smoke | `packages/auth/test/login.test.ts::opens a session` |
| AUTH-LOGIN-02 | A wrong password is refused with no session cookie | AC-LOGIN-2 | automated | integration | critical | smoke, security | `packages/auth/test/login.test.ts::refuses a wrong password` |
| AUTH-LOGIN-03 | An unknown e-mail gets the same refusal as a wrong password, so no account is revealed | AC-LOGIN-3 | automated | integration | critical | security | `packages/auth/test/login.test.ts::same refusal for unknown e-mail` |
| AUTH-LOGIN-04 | Signing in with an unconfirmed e-mail is refused, with the confirmation link sent again | AC-LOGIN-4 | automated | integration | high | regression | `packages/auth/test/login.test.ts::unconfirmed e-mail` |
| AUTH-LOGIN-05 | The 5th wrong attempt locks the account | AC-LOGIN-5 | automated | integration | critical | security | `packages/auth/test/lockout.test.ts::locks at 5` |
| AUTH-LOGIN-06 | The 4th wrong attempt does not lock the account | AC-LOGIN-5 | automated | unit | high | regression | `packages/auth/test/lockout.test.ts::open at 4` |
| AUTH-LOGIN-07 | After signing in, the dashboard of the person's workspace is shown | AC-LOGIN-1 | manual | e2e | high | smoke | manual |

- Happy path: `01`. Expected error: `02`, `03`, `04`. Limit: `05`, `06`, one on each side of the boundary.
- `07` is the one journey in the smoke list; the rule checks stay at the lower level (TM-06).

### Authentication · Password reset

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| AUTH-RESET-01 | A registered e-mail receives one reset link | AC-RESET-1 | automated | integration | critical | smoke | `packages/auth/test/reset.test.ts::sends one link` |
| AUTH-RESET-02 | An unknown e-mail gets the same answer as a registered one, with no message sent | AC-RESET-2 | automated | integration | critical | security | `packages/auth/test/reset.test.ts::same answer` |
| AUTH-RESET-03 | The link stops working after 1 hour | AC-RESET-3 | automated | integration | critical | security | |
| AUTH-RESET-04 | The link works only once | AC-RESET-4 | automated | integration | critical | security | |
| AUTH-RESET-05 | A new password that breaks the policy is refused, with the old one still valid | AC-RESET-5 | automated | integration | high | regression | `packages/auth/test/reset.test.ts::policy` |

### Workspaces · Isolation

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| WS-ISO-01 | A member of workspace A cannot read any record of workspace B | AC-ISO-1 | automated | integration | critical | smoke, security | `packages/core/test/isolation.test.ts::cross-workspace read` |
| WS-ISO-02 | A member of workspace A cannot change a record of workspace B | AC-ISO-2 | automated | integration | critical | security | `packages/core/test/isolation.test.ts::cross-workspace write` |
| WS-ISO-03 | Switching to a workspace the person does not belong to is refused | AC-ISO-3 | automated | integration | critical | security | `packages/core/test/isolation.test.ts::switch refused` |

### Members · Invite a member

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| MEM-INVITE-01 | An invite sent by an owner is stored as pending | AC-INV-1 | automated | integration | high | regression | `packages/core/test/invite.test.ts::creates pending` |
| MEM-INVITE-02 | An invite expires after 7 days | AC-INV-2 | automated | integration | high | regression | |
| MEM-INVITE-03 | An invite can be accepted only once | AC-INV-3 | automated | integration | high | security | `packages/core/test/invite.test.ts::single use` |
| MEM-INVITE-04 | A member without the admin role cannot invite | AC-INV-4 | automated | integration | critical | security | `packages/core/test/invite.test.ts::role check` |

### Members · Remove a member

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| MEM-REMOVE-01 | A removed member loses access at once | AC-REM-1 | automated | integration | critical | security | `packages/core/test/remove.test.ts::loses access` |
| MEM-REMOVE-02 | The last owner cannot be removed | AC-REM-2 | automated | integration | critical | security | `packages/core/test/remove.test.ts::last owner` |
| MEM-REMOVE-03 | A member can leave a workspace and the owner is notified | AC-REM-3 | automated | integration | normal | | `packages/core/test/remove.test.ts::leave` |

## A worked audit of the tables above

```markdown
# Test management audit · Login, Password reset, Isolation, Invite, Remove · 2026-12-01

## Tree
| Area | Features | Scenarios | With a proof |
| --- | --- | --- | --- |
| Authentication | 2 | 12 | 10 |
| Workspaces | 1 | 3 | 3 |
| Members | 2 | 7 | 6 |

## Findings
1. **unproven · high** `AUTH-RESET-03`, `AUTH-RESET-04`: the reset-link lifetime and single use are critical and have no proof. Breaks: AC-RESET-3, AC-RESET-4. Fix: write two integration tests, one with the clock moved past 1 hour, one using the link twice.
   - Fact: the Proof cell of both rows is empty.
2. **loose · high** `MEM-REMOVE-01`: the proof asserts that the removal call returned 200 and nothing else. Breaks: AC-REM-1. Fix: after the removal, call a protected route as the removed member and assert it is refused.
   - Fact: `packages/core/test/remove.test.ts:31` asserts `status === 200` only.
   - Inference: the test would pass if the member kept access, because no later request is made.
3. **unproven · medium** `MEM-INVITE-02`: the 7-day expiry has a scenario and no proof. Breaks: AC-INV-2. Fix: an integration test with the clock moved past 7 days.
4. **missing · medium** AC-LOGIN-5 states a 15-minute lock; no scenario covers the lock ending. Fix: add a scenario for the account opening again after 15 minutes.
   - Fact: no row of Login mentions the end of the lock.
5. **title · low** `MEM-REMOVE-03`: two rules, leaving and notifying the owner. Fix: split it, and keep each ID stable (TM-03, TM-05).

## Gaps
- Lock end (finding 4): the time and whether it ends by itself or by e-mail. Decides: the owner of AC-LOGIN-5.

## Lists
- Smoke (5): AUTH-LOGIN-01, AUTH-LOGIN-02, AUTH-LOGIN-07, AUTH-RESET-01, WS-ISO-01
- Regression: Authentication, Workspaces, Members

## What was not checked
- Whether each proof marked as present would fail if its rule were broken; only `MEM-REMOVE-01` was read at the assertion.
- The features without a table above: Session, Create a workspace, Switch workspace, Change a role.
```

## Anti-pattern and its correction

| Anti-pattern | Why it fails | Correction |
| --- | --- | --- |
| `Test login` | Names a topic, not a rule; no verdict can be read against it | `AUTH-LOGIN-02` A wrong password is refused with no session cookie |
| `Login works and the dashboard is shown` | Two rules in one verdict (TM-03) | Two scenarios: `AUTH-LOGIN-01` (a session opens) and `AUTH-LOGIN-07` (the dashboard is shown) |
| `User clicks Forgot password, types an e-mail, presses Send` | A step list, not a statement (TM-02) | `AUTH-RESET-01` A registered e-mail receives one reset link |
| `MEM-REMOVE-02` proof: `expect(res.status).toBe(200)` | Loose (TM-07): it passes even when the last owner was removed | Assert the refusal status, the error body and that the owner row still exists |
| Renumbering `AUTH-LOGIN-04` to `03` after deleting `03` | History and reports lose their link (TM-05) | Move `03` under `## Retired`, keep `04` as it is |
| One area called `Login page` | A screen, not a capability | Area `Authentication`, feature `Login` |

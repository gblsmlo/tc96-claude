---
description: How a board issue gets its capability, the platform catalog of capability keys, and how a missing one is registered.
---

# Board capabilities

A capability is a permanent area of what the product does, such as "who may do what" or "charging a client". It never closes: features and tasks are delivered inside it. Every issue a board skill creates carries exactly one capability, so the board can be read by area. `board-multica` and `board-gh` read this file before they create an issue.

## Choosing the capability

1. **The project's own list first.** Use a capability the board already has: a `capability:*` label, or an option of the Multica `Capability` property. Its spelling wins over this file.
2. **Then the platform catalog** below, for work on the foundations every tc96 SaaS shares.
3. **Then the product domain:** one capability per domain package, keyed by its folder under `packages/core/` (`packages/core/contracts` is `contracts`). Read the folder names; never guess a domain.
4. **Anything else is asked.** A key that is in none of the three is proposed to the person, never created on the spot.

One issue, one capability: the area whose code or decisions the issue changes. When the work crosses areas, pick the one that owns the contract being changed, and name the others in the body.

Key format: lowercase, kebab-case, singular as the package is. The label is `capability:<key>`.

## Platform catalog

| Key | Covers | Typical place in a tc96 repo |
| --- | --- | --- |
| `auth` | sign-in, sign-up, sessions, accounts, password reset, social sign-in | `packages/auth/*` |
| `rbac` | roles, permissions, the access matrix, who may do what | an access package, the `can*` functions |
| `tenancy` | organizations or workspaces, members, invitations, tenant isolation (RLS) | `organization-scope`, `tenancy.ts` |
| `users` | the user profile and user management | `packages/core/users` |
| `billing` | plans, subscriptions, charges, the payment provider and its webhooks | `packages/infra/<payment provider>` |
| `notifications` | email, in-app, push, SMS and WhatsApp messages sent to people | a provider package, a notifications module |
| `integrations` | adapters to third-party providers that are not billing or notifications | `packages/infra/<provider>` |
| `ai` | the model gateway, prompts, agents, AI usage and budget | an AI package, `ai-usage` |
| `files` | upload, storage and download of files | a storage provider package |
| `audit` | the audit trail and the activity history of a record | `observability` audit, an activity package |
| `observability` | logs, traces, metrics, error tracking | `packages/infra/observability` |
| `data` | schema, migrations, seeds, backups | `packages/infra/database` |
| `ui` | the design system, layout, navigation and shared components | `packages/ui` |
| `devops` | CI, deploy, environments, infrastructure as code | `.github/`, `packages/infra/iac/*` |
| `tooling` | repository tooling, test runners, lint and boundary rules | `packages/tooling/*` |

## Registering a capability that is missing

A key from the catalog or from a domain folder may be created on the board when it is missing, because its vocabulary is already fixed here. Any other key needs the person's request.

| Board | Command |
| --- | --- |
| Multica | `multica label create --name "capability:<key>" --color "#7c3aed" --description "<covers>"` |
| GitHub | `gh label create "capability:<key>" --color 7c3aed --description "<covers>"` |

Every capability label has the same color, so the family reads as one on the board. When a Multica workspace has the `Capability` property (created by the `multica` skill's bootstrap), the capability goes on the property instead of a label.

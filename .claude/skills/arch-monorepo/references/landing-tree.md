# Landing tree — from a feature to its files

Walk it in writing, one line per answer, before any file is created. The rules are in [Feature Architecture](../../../docs/architecture/feature-architecture.md) § 2, § 9 and § 10.

## 1. Name the capability

```
Does the feature change a rule, a refusal or the data of a capability that exists?
├── yes, one ─────────────► that capability owns it
├── yes, several ─────────► the one whose CONTRACT changes owns it; the others are reached through § 10
└── no ───────────────────► do the four questions of § 2 all say yes?
                             ├── yes ──► propose a NEW capability to the person, with the four answers; stop until they decide (ARCH-03)
                             └── no ───► it is part of an existing capability you have not found: search core/ for its nouns
```

Stalled answers:

| You hear | It is |
| --- | --- |
| "the dashboard needs…" | a screen; find the capability whose data the dashboard shows |
| "a new `reports` package" | usually a read across capabilities; each capability exposes what its rows mean, and the reporting screen composes |
| "it is a technical thing: PDF, email, upload" | a provider (`infra/<provider>`) behind a port of the capability that needs it, or a platform capability (`notifications`, `files`) |
| "it is small, put it in `shared`" | `ARCH-13`: the kernel holds values several capabilities share, not one capability's rule |

## 2. Write the feature sentence

`<who> can <do what>, and it is done when <observable result>.` If it does not fit, it is two features.

## 3. Walk the rows of the vertical

For each row, answer **touches / does not touch** and, when it touches, the file and the change. The order is the order of dependency: what is decided first is what the next row needs.

| Row | Touches when | File |
| --- | --- | --- |
| Contract | a caller sends or sees something new | `core/<c>/src/<c>.contract.ts` |
| Rule | the product decides something new | `core/<c>/src/<c>.rules.ts` |
| Refusal | the product can now say a new "no" | `core/<c>/src/<c>.refusals.ts` |
| Gateway | the domain needs a new fact or write from the world | `core/<c>/src/<c>.gateways.ts` |
| Use-case | a new thing the capability does, or a changed one | `core/<c>/src/<c>.use-cases.ts` |
| Door | a new export someone outside needs | `core/<c>/src/index.ts`, `package.json` `exports` |
| Table, migration | the storage shape changes | `infra/database/src/schemas/<c>.ts`, `drizzle/` |
| Store | a gateway method is new or changed | `infra/database/src/<c>/<c>.store.ts` |
| Provider | an external system is called | `infra/<provider>/src/client.ts` |
| Drift test | the contract or the table changed | `infra/database/test/<c>.contract.test.ts` |
| Entry adapter, refusal map, composition | a route, job or webhook is new; a refusal is new; a use-case gained a dependency | the server app: hand to `arch-app` |
| Client call, screen, form | a person sees or does something new | the client app: hand to `arch-app` |

**No row creates a folder.** If an answer says "a new folder named after the feature", go back to step 1 (`ARCH-02`).

## 4. Doors

For every new export: who imports it, and why it cannot stay private. An export with no importer is private.

## 5. Other capabilities

For every fact the feature needs from another capability:

```
port in this capability, filled in the composition root ──► preferred
type or use-case from the owner's door ──────────────────► allowed; record the lateral edge (MONO-12)
the owner's table, store or internal file ───────────────► never (ARCH-06, ARCH-07, ARCH-08)
```

## Output

```
Capability: <key> (owner); others reached: <key> via <port | door>
Feature: <sentence>
| Row | File | Change |
Doors: <export> — <importer> — <reason>
Gaps: <what the person must decide>
```

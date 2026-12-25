# Security

Status: in force · Applies to: the tasks app

This project's security decisions: one row per topic, then the registries. A row missing here is a finding.

## Topics

| Topic | Here | Source |
|---|---|---|
| Authorization | each use-case receives the id of the person who acts and compares it with the owner of the task | `ARCHITECTURE.md` |
| Input validation | each use-case trims and checks its input before it saves | `ARCHITECTURE.md` |
| Errors and logging | a use-case returns a refusal as a value and logs nothing about a person | `AGENTS.md` |

## Registries

### Permissions

| Action | Who may | Checked in | Test |
|---|---|---|---|
| Create a task | any person, for themself | `src/tasks/create-task.ts` | `test/tasks/create-task.test.ts` |

### Personal data

A row before the field is stored.

| Data | Why kept | Stored in | Who may read | Logged |
|---|---|---|---|---|
| `ownerId` | to know whose task it is | the task | the owner | no |

# Storage

Status: draft · Applies to: ...

<!-- Where this project keeps client-side state: one row per storage type, then the registry. A type's definition lives in its source, never here. Who owns which state: FRONTEND.md, "Data and state". -->

## Types

<!-- "Here": what this project keeps in it and the one module that reaches it. "Source": the doc that defines it. -->

| Type | Here | Source |
|---|---|---|
| URL: path and query params | ... | [tc96 TanStack Router, search params](https://github.com/gblsmlo/tc96-claude/blob/main/plugins/tc96/docs/tanstack/tanstack-router-search-params.md) |
| Memory | ... | ... |
| Local storage | ... | ... |
| Session storage | ... | ... |
| Cookies | ... | ... |
| IndexedDB | ... | ... |
| Cache API | ... | ... |

## Registry

<!-- One row per key or database alive in the code. A key not listed here is a finding. -->

| Key or name | Type | Owner (feature) | Version | Holds | Cleared when |
|---|---|---|---|---|---|

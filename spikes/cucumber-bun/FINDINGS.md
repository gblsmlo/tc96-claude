# Spike: cucumber-js under Bun

Versions: Bun 1.5.0, Node 26.13.0, @cucumber/cucumber 13.3.0. Command: `bun --bun cucumber-js`.

| Check | Bun | Node |
| --- | --- | --- |
| `.ts` step definitions, no loader (config `import: ["features/steps/**/*.ts"]`) | works | works (type stripping) |
| Steps run inside Bun (`typeof Bun`) | yes | no |
| Steps that import `bun:sqlite` | works | fails: `ERR_UNSUPPORTED_ESM_URL_SCHEME` |
| `--parallel 2` | fails: `supportCodeLibraryBuilder.default.reset` is undefined on worker 0 | works |
| `--shard 1/2`, `--shard 2/2` | works (3 + 3 of 6 scenarios) | not run |
| Contract that throws `not implemented` | red, exit 1, points at the step file:line | — |
| Undefined step | exit 1, prints a snippet | — |
| Pending step (strict default) | exit 1 | — |
| `--dry-run` with an undefined step | exit 0; count with `--format message` and `"status":"UNDEFINED"` | — |
| `--format usage` (dry-run) | lists each step pattern and where it is used | — |
| `--tags "@spec-x and @AC-n"` | selects one AC | — |
| `# language: pt` (Funcionalidade, Regra, Exemplo, Dado, Quando, Então) | works | — |
| Formats json, html, junit, message | written | — |

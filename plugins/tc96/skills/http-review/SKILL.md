---
name: http-review
description: "Reviews an existing API's HTTP contract, read-only: runs eight curl probes and reports findings by severity with HTTP-* IDs. New routes are http-contract; cache policy is http-cache; one failing request is http-diagnose."
tags:
  - skill
  - http
  - backend
  - code-review
docs:
  - ../../referencias/http.md
  - ../../referencias/http-metodos-e-semantica.md
  - ../../referencias/http-status-e-redirecionamento.md
  - ../../referencias/http-cache-e-requisicoes-condicionais.md
  - ../../referencias/http-cors.md
  - ../../referencias/http-negociacao-de-conteudo-e-range.md
  - ../../referencias/http-specs-e-rfcs.md
---

# http-review

Reviews the HTTP contract of an API that already exists, the whole service or the routes of a PR, and reports findings with `HTTP-*` IDs. Read-only: it runs probes and reads code, and edits nothing. It says what to run, in what order to scan, how to classify and how to report; the text of the rules is in http.md § 6. The skill contract it implements is http.md § 7.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [HTTP](../../referencias/http.md) §§ 2, 6, 6.1 | the mental model, the rules, the critical ones | before step 2 |
| [mapa-de-ids.md](references/mapa-de-ids.md) | the 74 `HTTP-*` by satellite and section | required before citing an ID |
| the satellite for the finding, through § 4 of http.md: [HTTP methods and semantics](../../referencias/http-metodos-e-semantica.md), [HTTP status and redirects](../../referencias/http-status-e-redirecionamento.md), [HTTP cache and conditional requests](../../referencias/http-cache-e-requisicoes-condicionais.md), [HTTP CORS](../../referencias/http-cors.md), [HTTP content negotiation and range](../../referencias/http-negociacao-de-conteudo-e-range.md), [HTTP specs and RFCs](../../referencias/http-specs-e-rfcs.md) | the text of the rules | step 4 |
| [sondas.md](references/sondas.md) | the eight probes, and what each one reveals | step 1 |
| [varredura-e-severidade.md](references/varredura-e-severidade.md) | the scan order by consequence, and the severity table | steps 2 and 3 |
| [relatorio-e-corte.md](references/relatorio-e-corte.md) | the finding format, and what is not a finding | step 4 |
| [antipadroes.md](references/antipadroes.md) | the full grid, with IDs | steps 2 and 4 |
| [fechamento.md](references/fechamento.md) | turning a probe into a test, and declaring the unverified | step 5 |
| `scripts/sondas.sh` | runs all eight probes against the running service | step 1 |
| `scripts/gerar-mapa-de-ids.sh` | regenerates the ID map across the four HTTP skills | authoring only |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is this status right?") | Answer from the rule's satellite with its ID. Write nothing. |
| Designing a new route | `http-contract`. |
| Freshness and conditional policy | `http-cache`. |
| One concrete failure under investigation | `http-diagnose`. |
| The handler in the framework | `elysia-build`, where the fix is usually made. |
| The suite that should cover this | `test-review`. |
| The service does not start | Run no probe; read the code and declare which probes did not run (fechamento.md item 6). |

## Steps

1. **Probe before reading.** An HTTP contract is invisible in the code: the handler looks right, the test passes, and the missing header only breaks behind a CDN or in another browser. Run `bash "${CLAUDE_SKILL_DIR}/scripts/sondas.sh" https://api.local /invoices/42 /invoices/42` and read sondas.md. Two probes stop the review:

   | Probe | If it shows | Why |
   | --- | --- | --- |
   | S5 | the write with a stale `If-Match` was applied | silent data loss under concurrency, not a style finding |
   | S8 | two error formats in the same API | an inconsistent public contract, and every new route widens it |

   S3 lights up most in this stack: in Hono, without the `methodNotAllowed` middleware, an unsupported method returns `404` instead of `405`.
2. **Scan in order** with varredura-e-severidade.md, by consequence: what corrupts data, then what lies about the result, then what breaks clients, then what degrades caching, then convention.
3. **Classify** with varredura-e-severidade.md § Severity: Blocking is what corrupts data or lies, High is what breaks clients today, Medium is debt.
4. **Report each finding** in the format of relatorio-e-corte.md. For a probe, the evidence is the `curl` output, with the status and the headers pasted. Apply its cut: the absence of a header the stack already emits, a consistent error format that is not your preferred one, and URL verbosity are not findings.
5. **Close** with fechamento.md: turn S3, S4, S5 and S6 into tests, order findings by severity and not by route, and declare what did not run. "Not verified" is not "no findings".

## Report

The findings in the format of relatorio-e-corte.md, ordered by severity, each with its `HTTP-*` ID in full and the probe or `file:line` behind it; then the probes that did not run and why.

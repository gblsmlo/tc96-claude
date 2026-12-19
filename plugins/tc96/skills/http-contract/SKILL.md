---
name: http-contract
description: "Decides an endpoint's HTTP contract: method, status, Location, idempotency key and a single error body (HTTP-* IDs), then checks it with curl. Cache goes to http-cache, blocked requests to http-diagnose, audits to http-review."
tags:
  - skill
  - http
  - backend
docs:
  - ../../referencias/http.md
  - ../../referencias/http-metodos-e-semantica.md
  - ../../referencias/http-status-e-redirecionamento.md
  - ../../referencias/hono-roteamento-e-contexto.md
  - ../../referencias/hono-validacao-e-rpc.md
  - ../../referencias/owasp-sessao-e-autorizacao.md
  - ../../referencias/rfc-9700-oauth-2-0-security-bcp.md
---

# http-contract

Decides what an endpoint says over HTTP: which method, which status and headers, what comes back in the body, how a retry stays safe. It states what to decide and in what order, never the text of the 74 `HTTP-*` rules (declared in § 6 of http.md), and checks the result with `curl` before delivering. The skill contract it implements is http.md § 7.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [HTTP](../../referencias/http.md) §§ 2, 5.1, 5.2 | the protocol's mental model; this skill's two trees | step 1 |
| [HTTP](../../referencias/http.md) §§ 6, 6.1, 6.2 | the rules, the critical ones, the canonical IDs | before citing an ID |
| [HTTP methods and semantics](../../referencias/http-metodos-e-semantica.md), [HTTP status and redirects](../../referencias/http-status-e-redirecionamento.md) | the two sources, inseparable | steps 1 and 2 |
| [HTTP](../../referencias/http.md) § 8 | what the stack already writes | step 5, before writing a header by hand |
| [metodo-e-status.md](references/metodo-e-status.md) | the two trees, with what each branch decides; obligations per status; redirects | steps 1 and 2 |
| [idempotencia-e-erro.md](references/idempotencia-e-erro.md) | safe retry, idempotency key, error body, hand-written headers | steps 3 to 5 |
| [autoverificacao.md](references/autoverificacao.md) | the 15 items, and the three `curl` calls worth most | step 6 |
| [antipadroes.md](references/antipadroes.md) | the grid, with IDs | before reporting |
| [mapa-de-ids.md](references/mapa-de-ids.md) | the 74 `HTTP-*` by satellite and section; the three `Vary` rules are not aliases, each adds an obligation, so cite the specific one | before citing an ID |
| [exemplo.md](references/exemplo.md) | a worked case | when a decision is unclear |
| `scripts/conferir.sh` | runs the step 6 `curl` calls and lists what requires reading | step 6 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("PUT or PATCH here?") | Answer from metodo-e-status.md with the rule ID. Write nothing. |
| `Cache-Control`, `ETag`, `304`, `If-Match`, `Vary`, or the question became "how long can this be stored" | `http-cache`. |
| A request the browser blocked, CORS, a wrong format | `http-diagnose`; the cause is the server's, not the client's. |
| Auditing the contract of an existing API | `http-review`. |
| Writing the handler in the framework | `elysia-build`; for Hono, [Hono routing and context](../../referencias/hono-roteamento-e-contexto.md). |
| Validating the body at runtime | `elysia-schema`; for Hono, [Hono validation and RPC](../../referencias/hono-validacao-e-rpc.md). |
| Authentication, session, tokens | [OWASP session and authorization](../../referencias/owasp-sessao-e-autorizacao.md), [RFC 9700 OAuth 2.0 security BCP](../../referencias/rfc-9700-oauth-2-0-security-bcp.md). |
| No running server to `curl` | Design from the rules, and report step 6 as not run. |

## Steps

1. **Pick the method** with the tree in metodo-e-status.md. The cut that decides nearly everything: a safe method does not write state (`HTTP-CORE-02`, `HTTP-METH-01`), and `PUT` replaces the whole representation (`HTTP-METH-03`).
2. **Pick the status** with metodo-e-status.md § Which status. A failure is never `2xx` (`HTTP-CORE-06`); each status carries the obligation that table names.
3. **Make a retryable write safe** with the tree in idempotencia-e-erro.md: a `POST` or `PATCH` that can be retried accepts an idempotency key (`HTTP-METH-09`).
4. **Fix one error body** for the whole API (`HTTP-SPEC-08`), as idempotencia-e-erro.md § Error body says.
5. **Check the stack before writing a header by hand**: idempotencia-e-erro.md § Headers the stack already writes. A hand-written header where the framework already emits one is a source of silent divergence.
6. **Check before delivering.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | The 15 items | autoverificacao.md | each holds, or is named in the report |
   | The server's real answer | `bash "${CLAUDE_SKILL_DIR}/scripts/conferir.sh" https://api.local /orders/42 /orders`, then `curl -i` on the route and read the headers; a `PATCH` on a route that only accepts `PUT` catches `HTTP-METH-07` | the contract is what the server answers, not what the handler appears to do |

## Report

Give the method, each status with its obligation, the idempotency decision and the error format, every rule ID written in full, the `curl` output, and what you did not verify.

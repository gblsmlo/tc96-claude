---
name: http-contract
description: Use when an endpoint's HTTP contract needs to be designed or changed — a new route, "PUT or PATCH", "which status should this return", a redirect, making a write safe to retry with an idempotency key, or standardizing an API's error body. Decides method, status, Location, idempotency and the error body by the HTTP-* rules, and checks the result with curl before delivering. Not for cache policy and conditional requests (not covered here), a request the browser blocks (http-diagnose), or auditing a whole API (http-review).
source: "[HTTP - Métodos e Semântica](.claude/referencias/http-metodos-e-semantica.md)"
tags:
  - skill
  - http
  - backend
---

# http-contract

> **Source of this skill:** [HTTP - Métodos e Semântica](.claude/referencias/http-metodos-e-semantica.md) and [HTTP - Status e Redirecionamento](.claude/referencias/http-status-e-redirecionamento.md), with the [HTTP](.claude/referencias/http.md) hub as the router. The 74 `HTTP-*` rules are declared in § 6 of the hub.
> This skill **does not contain** the text of the rules — it says what to decide, in what order, and what to check with `curl` before delivering.

Contract this skill implements: [HTTP](.claude/referencias/http.md) § 7 ("Contrato de skill").

---

## When to use

There is an endpoint to design or change, and the questions are **which method**, **which status**, **what comes back in the body**.

| Situation | Go to |
| --- | --- |
| `Cache-Control`, `ETag`, `304`, `If-Match`, `Vary` | `http-cache` |
| a blocked request, CORS, wrong format | `http-diagnose` |
| auditing the contract of an existing API | `http-review` |
| writing the handler in the framework | `elysia-build` · [Hono - Roteamento e Contexto](.claude/referencias/hono-roteamento-e-contexto.md) |
| validating the body at runtime | `elysia-schema` · [Hono - Validação e RPC](.claude/referencias/hono-validacao-e-rpc.md) |
| authentication, session, tokens | `OWASP - Sessão e Autorização` · `RFC 9700 - OAuth 2.0 Security BCP` |

---

## Minimum loading

| Order | Load | Why |
| --- | --- | --- |
| 1 | [HTTP](.claude/referencias/http.md) § 2 | the protocol's mental model |
| 2 | [HTTP](.claude/referencias/http.md) § 5.1 and § 5.2 | this skill's two trees |
| 3 | [HTTP](.claude/referencias/http.md) § 6 + § 6.1 + § 6.2 | rules, critical ones, and the canonical IDs |
| 4 | [HTTP - Métodos e Semântica](.claude/referencias/http-metodos-e-semantica.md) · [HTTP - Status e Redirecionamento](.claude/referencias/http-status-e-redirecionamento.md) | the two sources, inseparable |
| 5 | [HTTP](.claude/referencias/http.md) § 8 | **before writing a header by hand** — the stack may already do it |

References in this skill:

| File | What for |
| --- | --- |
| `.claude/skills/http-contract/references/metodo-e-status.md` | the two trees, with what each branch decides |
| `.claude/skills/http-contract/references/idempotencia-e-erro.md` | safe retry, idempotency key, error body, hand-written headers |
| `.claude/skills/http-contract/references/autoverificacao.md` | the 15 items, and the three `curl` calls that are worth most |
| `.claude/skills/http-contract/references/antipadroes.md` | the grid, with IDs |
| `.claude/skills/http-contract/references/mapa-de-ids.md` | the 74 `HTTP-*` by satellite and section, and the note about `Vary` |
| `.claude/skills/http-contract/references/exemplo.md` | worked case |
| `.claude/skills/http-contract/scripts/conferir.sh` | runs the Step 6 `curl` calls and lists what requires reading |

**The § 6.2 note that matters most here:** the three `Vary` rules **are not aliases** — each adds a concrete obligation. Cite the specific one when the context is specific.

---

## Step 1 — Which method

`.claude/skills/http-contract/references/metodo-e-status.md`. The cut that decides nearly everything: **a safe method does not write state** (`HTTP-CORE-02`, `HTTP-METH-01`), and `PUT` replaces the **whole** representation (`HTTP-METH-03`).

---

## Step 2 — Which status

A failure is **never** `2xx` (`HTTP-CORE-06`). `201` carries `Location`; `204` has no body; `405` carries `Allow`; `401` carries `WWW-Authenticate`; `429`/`503` carry `Retry-After`.

---

## Step 3 — Idempotency and retry

A `POST`/`PATCH` that can be retried accepts an **idempotency key** (`HTTP-METH-09`). Without it, the client's retry creates the second order — and the client has no way to know.

---

## Step 4 — Error body

**One format across the whole API** (`HTTP-SPEC-08`). Two formats is an inconsistent public contract, and every new route widens the problem.

---

## Step 5 — Before writing a header by hand

Check [HTTP](.claude/referencias/http.md) § 8: the stack may already do it. A hand-written header where the framework already emits one is a source of silent divergence.

---

## Step 6 — Self-check before delivering

```bash
bash .claude/skills/http-contract/scripts/conferir.sh https://api.local /orders/42 /orders
```

Fifteen items in `.claude/skills/http-contract/references/autoverificacao.md`. **What is worth most:** `curl -i` on the route and reading the headers for real — especially a `PATCH` on a route that only accepts `PUT`, which catches `HTTP-METH-07` (`404` instead of `405` with `Allow`).

---

## Step 7 — Closing

1. **Run the `curl`.** The contract is what the server answers, not what the handler appears to do.
2. **If the question became "how long can this be stored"**, it is `http-cache`.
3. **If the browser blocked it**, it is `http-diagnose` — and the cause is the server's, not the client's.
4. **Declare what you did not verify.**

---

## Example

An order creation endpoint: `POST` with an idempotency key, `201` with `Location`, a validation error as `422` in the API's single format, and `405` with `Allow` for an unsupported method. `curl -i` showed the route returned `404` on `PATCH` — the missing middleware, not the handler.

Full case: `.claude/skills/http-contract/references/exemplo.md`.

---

## Related

- [HTTP - Métodos e Semântica](.claude/referencias/http-metodos-e-semantica.md) · [HTTP - Status e Redirecionamento](.claude/referencias/http-status-e-redirecionamento.md) — the sources
- [HTTP](.claude/referencias/http.md) § 2, § 5, § 6, § 7, § 8
- `http-cache` · `http-diagnose` · `http-review` — the sibling skills
- `elysia-build` — the mechanism that implements this contract

---
name: http-diagnose
description: "Finds why a request fails between client and server: CORS model, preflight, exposed headers, 415 versus 406, charset. Proves it with five curl probes (HTTP-CORS, HTTP-NEG IDs). Design is http-contract; audits are http-review."
tags:
  - skill
  - http
  - backend
docs:
  - ../../referencias/http.md
  - ../../referencias/http-cors.md
  - ../../referencias/http-negociacao-de-conteudo-e-range.md
rules:
  - ELYSIA-LIFE
---

# http-diagnose

Finds the cause when a request does not arrive, or arrives in the wrong format: the CORS failure model, content negotiation, and what is not CORS. It says what to probe, in what order to eliminate hypotheses, and what the probe output means; the text of the rules is in http.md § 6. The skill contract it implements is http.md § 7.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [HTTP](../../referencias/http.md) §§ 5.4, 5.5 | this skill's two trees | step 2 |
| [HTTP](../../referencias/http.md) §§ 6, 6.2 | rules and canonical IDs | before citing an ID |
| [HTTP CORS](../../referencias/http-cors.md) | the CORS source | steps 2 and 3 |
| [HTTP content negotiation and range](../../referencias/http-negociacao-de-conteudo-e-range.md) | the negotiation source | step 4, when the symptom is format and not blocking |
| [modelo-de-falha.md](references/modelo-de-falha.md) | "is it really CORS?" and the failure model, branch by branch | steps 2 and 3 |
| [formato-e-encoding.md](references/formato-e-encoding.md) | `415` against `406`, language, charset | step 4 |
| [sondas.md](references/sondas.md) | the five probes, and how to read each result | steps 2 and 3 |
| [relatorio-e-corte.md](references/relatorio-e-corte.md) | the finding format, and what is not CORS | steps 5 and 6 |
| [antipadroes.md](references/antipadroes.md) | the grid, with IDs | before reporting |
| [mapa-de-ids.md](references/mapa-de-ids.md) | the 74 `HTTP-*` by satellite and section | before citing an ID |
| `scripts/sondas-cors.sh` | runs all five probes and prints the reading of each | step 2 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does CORS block the request?") | Answer from modelo-de-falha.md with the rule ID. Write nothing. |
| Designing method and status | `http-contract`. |
| Freshness policy, `ETag`, conditionals | `http-cache`. |
| Auditing the whole API | `http-review`. |
| Elysia's `cors` plugin with a permissive default | `elysia-diagnose` (`ELYSIA-LIFE-12`): the same finding from the plugin side. |
| The server does not answer, so no probe can run | Report the probes as not run; say what the server log must show. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Hold two facts.** CORS is a server decision, so changing the client is never the fix. `curl` does not do CORS, and that is why it helps: it shows what the server answers without the browser in the way.
2. **Decide whether it is CORS** with modelo-de-falha.md § Is it really CORS?: half of all "CORS errors" are the server not responding, and the browser's message is the same. Run `bash "${CLAUDE_SKILL_DIR}/scripts/sondas-cors.sh" https://api.local/invoices http://localhost:5173`. Probe 2 pays most: a preflight that returns `401`, `404` or `405` means the problem is the preflight, not the real call.
3. **Walk the failure model** with modelo-de-falha.md § The failure model, branch by branch. The branches are: origin not allowed, preflight not handled, request header not listed, response header not exposed, credentials with `origin: '*'` (`HTTP-CORS-02`), missing `Vary: Origin` (`HTTP-CORS-03`). Run probe 4 (is `Vary: Origin` still there when the origin is refused?); almost nobody does.
4. **Check format, language and encoding** with formato-e-encoding.md (`415` against `406`, charset).
5. **Apply the cut** before proposing a fix: relatorio-e-corte.md § The cut: what is not CORS. A failure that is not CORS and is treated as CORS loosens the policy without solving anything.
6. **Close.**
   - The fix is on the server. A proposal that touches the client is wrong.
   - An origin echoed without a list is a security finding (`HTTP-CORS-01`), not configuration.
   - When the preflight is the cause, also check its cache (`Access-Control-Max-Age`).

## Report

Write each finding in the format of relatorio-e-corte.md. Its evidence is the `curl` output with the header pasted in; "looks like CORS" is not evidence. Then say what you did not verify.

---
description: "O hook block-remote-db: nega o comando que traz uma URL de banco cujo host não é local; quando roda, o que nega e o que deixa passar."
docs:
  - https://code.claude.com/docs/en/hooks.md
---

# block-remote-db

Script: [`hooks/block-remote-db.py`](../../../hooks/block-remote-db.py)

Antes de cada comando Bash que traz uma URL de banco, o hook confere o host da URL. Se o host não for local, nega o comando e devolve o motivo ao Claude.

**Por que existe:** migração, seed e `psql` contra o banco local são rotina e rodam sem pergunta. O mesmo comando com a URL de um banco remoto pode apagar dados de produção, e nenhuma regra de permissão distingue os dois.

## Quando roda

- **Evento:** `PreToolUse`, com matcher `Bash` e um `if` por esquema: `Bash(*postgres*://*)`, `Bash(*mysql://*)`, `Bash(*mariadb://*)`, `Bash(*mongodb*://*)`.
- **`timeout`:** 15 s.
- **`onFailure: block`:** se o próprio hook falha (erro ou timeout), o comando é barrado.
- **Onde está ligado:** no `hooks.json` do plugin, para toda a sessão.

## O que faz

Procura no comando toda URL `postgres://`, `postgresql://`, `mysql://`, `mariadb://`, `mongodb://` ou `mongodb+srv://` e lê o host de cada uma.

Host local, que passa:

- endereço de loopback (`127.0.0.1`, `::1`) e `localhost`;
- `host.docker.internal`;
- nome sem ponto, como `db`, que é um serviço do compose;
- nome terminado em `.localhost`, `.test` ou `.local`.

Qualquer outro host é negado, inclusive IP de rede privada (`10.x`, `192.168.x`).

## Respostas

- **Liberado:** sai com 0, sem saída.
- **Negado:** `permissionDecision: "deny"` com o motivo, por exemplo:

```
Database URL points at `db.abc.supabase.co`, which is not a local host. Only local databases (localhost, a compose service) are reached from this machine; a remote database is the person's to run.
```

## Requisitos

- `python3` no PATH.

## Teste manual

```bash
printf '%s' '{"tool_input":{"command":"psql postgres://u:p@db.example.com/app"}}' | python3 -I plugins/tc96/hooks/block-remote-db.py
```

Sai um JSON com `"permissionDecision": "deny"`. Trocando o host por `localhost`, não sai nada.

Testado em 2026-12-18, chamando o script direto: 8 comandos com host local ou sem URL e 6 com host remoto. Todos com o resultado esperado. Ainda não foi visto disparando numa sessão real do Claude Code.

## Limitações

- **Só lê o comando que o Claude digitou.** A URL que vem de um `.env` ou de dentro de um script (`bun run db:migrate`) não aparece no comando e passa.
- **Host escrito como variável passa** (`postgres://u@$DB_HOST/app`): o hook não sabe o valor.
- **Não aceita variável `*_LOG`** de depuração, ao contrário dos outros hooks do pacote.

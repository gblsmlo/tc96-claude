# git-commit-check

Script: [`.claude/skills/conventional-commit/scripts/git-commit-check.py`](../../../skills/conventional-commit/scripts/git-commit-check.py), interno da skill `conventional-commit`

Antes de cada `git commit` feito pela skill `git-ship` ou com a skill `conventional-commit`, o hook varre o que o commit vai acrescentar em busca de segredos e valida a mensagem com o `check_message.py`. Se achar um problema, nega o comando e devolve o motivo ao Claude.

**Por que existe:** a documentação do Claude Code dá a varredura de segredos no commit como o exemplo de hook que deve bloquear mesmo quando ele próprio falha ([best practices](https://code.claude.com/docs/en/best-practices.md), "Enforce steps with hooks"): melhor barrar o commit do que deixá-lo passar sem varredura. Antes, a validação da mensagem dependia de o agente lembrar de rodar o `check_message.py`.

## Quando roda

- **Evento:** `PreToolUse`, com matcher `Bash` e `if: "Bash(git *commit*)"`. O Claude Code separa comandos compostos, então `git add x && git commit -F msg` também dispara. O padrão `git *commit*` (e não `git commit*`) cobre também `git -C <pasta> commit`.
- **`timeout`:** 30 s.
- **`onFailure: block`:** se o próprio hook falha (erro ou timeout), o commit é barrado.
- **Onde está ligado** (frontmatter):
  - skill `git-ship`: só enquanto ela roda;
  - skill `conventional-commit`: pelo resto da sessão, depois que a skill é invocada.
- O comando procura o script, nesta ordem, em `${CLAUDE_SKILL_DIR}/scripts`, `$CLAUDE_PROJECT_DIR/.claude/skills/conventional-commit/scripts` (pacote no projeto), `~/.claude/skills/conventional-commit/scripts` (pacote na máquina) e `$CLAUDE_PLUGIN_ROOT/skills/conventional-commit/scripts` (pacote como plugin). Se não achar em nenhum, sai com 0.
- O script fica ao lado do `check_message.py` e o chama pelo caminho vizinho.
- **O `if` é só um filtro de desempenho.** A documentação avisa que ele é best-effort. O script confere sozinho se o comando é um `git commit` e sai em silêncio quando não é.

## O que faz

### 1. Segredos (bloqueia)

**O que varre:** as linhas acrescentadas por:
- o diff staged;
- o que o mesmo comando vai pôr no commit. O hook roda antes de o comando executar, então um `git add` anterior ao `git commit` ainda não aconteceu. Por isso entram também:
  - os caminhos de `git add <caminhos>`, incluindo arquivos não rastreados;
  - `git add -A` ou `git add .`;
  - `git commit -a`;
  - `git commit <caminhos>`;
  - `git add -u` (arquivos rastreados);
  - `git add -A`, que olha o repositório inteiro, mesmo quando é rodado numa subpasta.

**Como lê o comando:**
- quebras de linha e `\` no fim da linha separam comandos, como no shell;
- um `cd` ou `pushd` antes do `git commit`, e o `git -C <pasta>`, mudam o repositório varrido;
- o diff é lido com prefixos `a/` e `b/` fixos e caminhos sem aspas, seja qual for o `diff.noprefix`, o `diff.mnemonicPrefix` ou o `core.quotePath` da máquina. Arquivos com acento ou espaço no nome também são varridos.

**O que fica sem varrer, e é avisado:** arquivos não rastreados acima de 5 MB e as linhas além das primeiras 200 mil. O hook não nega por isso. Ele devolve a lista como contexto ("did not scan part of this commit"), para o agente conferir à mão.

**O que procura:**

| Tipo | Exemplos |
|---|---|
| chaves e tokens com formato conhecido | chave privada (`-----BEGIN … PRIVATE KEY-----`), AWS (`AKIA…`), GitHub (`ghp_…`, `github_pat_…`), GitLab, Slack (token e webhook), Google (`AIza…`), Stripe live, Anthropic (`sk-ant-…`), OpenAI, npm |
| atribuição com valor literal | `password`, `secret`, `api_key`, `access_token`, `client_secret` etc. com um valor entre aspas de 12 ou mais caracteres. Valores que parecem placeholder (`example`, `changeme`, `your-…`, `${…}`, `process.env`, `test`, `dummy`) passam |
| URL de banco com senha | `postgres://user:senha@host`, `mysql://…`, `mongodb://…`, `redis://…`, exceto para `localhost`, `127.0.0.1`, `db`, `postgres` e outros hosts de desenvolvimento |
| arquivos pelo nome | `.env` e `.env.*` (menos `.env.example`, `.sample`, `.template`, `.dist`, `.defaults`), `*.pem`, `*.key`, `*.p12`, `id_rsa`, `credentials.json`, `service-account*.json` |

**Como responde:**
- o motivo traz `arquivo:linha`, o tipo e só os 4 primeiros caracteres do valor; o segredo nunca volta inteiro;
- uma linha com `gitleaks:allow` ou `pragma: allowlist secret` é ignorada, para falsos positivos confirmados.

### 2. Mensagem (nega com ERROR, avisa com WARN)

**De onde lê a mensagem:** `-m` (vários são juntados), `-F <arquivo>` ou o heredoc em `-m "$(cat <<'EOF' … EOF)"`. Roda o `check_message.py` da skill `conventional-commit` sobre ela.
- **ERROR** nega o commit, com a saída do checker.
- **WARN** deixa passar e devolve os avisos como contexto.

**Quando não valida** (regra CC-10: a convenção do repositório vence):
- o repositório tem `commitlint.config.*`, `.commitlintrc*` ou a chave `commitlint` no `package.json`. O commitlint do repositório decide;
- menos de 60% dos últimos 20 commits seguem Conventional Commits;
- a mensagem não dá para ler daqui: editor, `--amend` ou `--no-edit` sem mensagem, `--fixup`, `-C`, ou `$(…)` que não é heredoc;
- o `check_message.py` não foi encontrado.

**Uma falha nesta parte nunca bloqueia o commit.** Só a varredura de segredos usa o `onFailure: block`.

## Respostas

| Situação | O Claude recebe |
|---|---|
| nada a dizer | nada (exit 0) |
| segredo ou mensagem com ERROR | `permissionDecision: "deny"` com o motivo; o comando não roda |
| mensagem só com WARN, ou parte do commit não varrida | `additionalContext` com os avisos ou a lista; o commit segue |
| o hook falhou (por exemplo, fora de um repositório git) | o Claude Code bloqueia pelo `onFailure: block` |

## Variáveis

| Variável | Efeito |
|---|---|
| `GIT_COMMIT_CHECK_LOG` | caminho de um log com uma linha por varredura e por checagem de mensagem |

## Requisitos

`python3` e `git`.

## Teste manual

```bash
jq -n --arg c 'git commit -m "Added stuff"' --arg d "$PWD" \
  '{tool_name:"Bash",tool_input:{command:$c},cwd:$d,hook_event_name:"PreToolUse"}' \
  | python3 -I .claude/skills/conventional-commit/scripts/git-commit-check.py
```

Num repositório que segue Conventional Commits, a saída é um `deny` com `CC-04`.

**Testado em repositórios temporários:** 36 cenários passaram. Treze deles cobrem os achados do code review (comandos em várias linhas, `diff.noprefix` e `diff.mnemonicPrefix`, nome com acento, `cd` antes do commit, `git -C`, `-F "$TMPDIR/msg"`, `git add -u`, `add -A` numa subpasta, mensagem que começa com `-`, aviso de truncamento). Entre os outros:
- segredo staged, e segredo num arquivo que o mesmo comando adiciona;
- `-am` e `commit <caminho>`;
- `.env` barrado e `.env.example` liberado;
- `gitleaks:allow`;
- URL de banco local liberada e remota barrada;
- mensagem por `-m`, `-F` e heredoc;
- avisos que não bloqueiam;
- repositório com commitlint e histórico fora do padrão;
- falha do próprio hook.

**Testado dentro do Claude Code** (2.1.325, `claude -p`, hook declarado com o mesmo `if` e o mesmo `onFailure` do frontmatter):

| Comando | Resultado |
|---|---|
| commit com uma chave AWS falsa staged | negado: `config.ts:1: AWS access key id (AKIA…)` |
| `git commit -m "Added the region config"` | negado com `CC-01` |
| `git commit -m "feat(config): add the region config"` | commit criado |

## Limitações

- **Só roda em pasta confiável.** Hooks de frontmatter ficam retidos até a pasta ser marcada como confiável, e a confiança **não passa para subpastas**: um worktree ou um repositório aninhado é uma pasta nova. No teste, numa subpasta não confiável do tc96-claude, o commit com a chave falsa passou sem o hook rodar, e o agente não tinha como saber. Por isso o `git-ship` nunca relata o hook como "passed" e também lê o diff ele mesmo.
- **É uma lista de padrões, não um scanner completo.** Um segredo sem formato conhecido e fora de uma atribuição passa. Para mais cobertura, rode `gitleaks` ou o secret scanning do GitHub no CI.
- **Só vale para os commits do Claude**, e só enquanto o `git-ship` roda ou depois de a skill `conventional-commit` ser invocada. Para valer em todo commit do Claude no projeto, declare o mesmo hook nos `hooks` do `.claude/settings.json`. Para valer também para as pessoas, use um hook `pre-commit` do próprio git.
- **Um `git commit` dentro de um script** (`bash release.sh`) não é visto: o hook só lê o comando que o Claude digitou.

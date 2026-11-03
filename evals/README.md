# Evals dos agentes frontend

Testes dos subagents `frontend-*` (Feature-Based Architecture) e `frontend-sliced-*` (Feature-Sliced Design), do hook `.claude/hooks/biome-format.sh` e da sonda FSD (`.claude/skills/fsd-review/scripts/fsd_probes.py`).

```
evals/
├── fixture/     app React em Feature-Based Architecture com defeitos plantados (ver DEFECTS.md)
├── fixture-fsd/ árvore FSD v2.1 com uma violação de cada regra e o gabarito da sonda (expected.tsv)
├── harness/     scripts que rodam os testes
└── results/     resultados guardados, um diretório por rodada
```

As rodadas criam pastas de trabalho **fora do repositório**, em `$TMPDIR/tc96-evals/` ou em `$EVAL_WORK`. Assim, repositórios git aninhados e `node_modules` nunca entram no projeto.

## Como rodar

| Comando | O que testa | Custo |
|---|---|---|
| `python3 -I evals/harness/static_check.py` | Frontmatter dos agentes: campos, valores, tools e skills existentes | grátis |
| `bash evals/harness/test_biome_hook.sh` | O hook do Biome com payloads sintéticos (12 casos) | grátis |
| `bash evals/harness/test_fsd_probes.sh` | A sonda FSD contra o gabarito, o modo review, `fsd-allow`, camada vazia, projeto não FSD e layout FBA (8 casos) | grátis |
| `bash evals/harness/run_routing.sh [R1 …]` | Qual agente o Claude escolhe para cada pedido em `harness/routing_cases.tsv` | ~US$ 0,20 por caso |
| `bash evals/harness/run_behavior.sh [explore review audit build sliced-review sliced-build sliced-audit]` | Cada agente trabalhando no fixture, com as permissões do `.claude/settings.json` | explore ~0,01 · review ~0,05 · build ~0,40 · audit ~0,80 |

Requisitos: `claude`, `bun`, `git`, `jq`, `python3` com `yaml`.

O `fixture/setup.sh <destino>` e o `fixture-fsd/setup.sh <destino>` montam o projeto de teste sozinhos:
1. copia a pasta `base/` do fixture e o `.claude/` atual do projeto;
2. cria o commit `baseline`;
3. aplica o patch do commit que o review deve bloquear;
4. roda `bun install`.

### Limitações conhecidas

- **Modo de permissão:** `--agent` não aplica o `permissionMode` do frontmatter. Por isso o `run_behavior.sh` passa o modo de cada agente com `--permission-mode`.
- **Pastas não confiáveis:** nelas, o Claude Code ignora os hooks de frontmatter e as regras de allow do `.claude/settings.json` do projeto. Os scripts passam a allowlist via `--allowedTools`, mas o hook do Biome não roda dentro do fixture. A integração do hook foi testada à parte, na raiz confiável do projeto (veja abaixo).
- **O roteamento varia entre rodadas.** Em tarefas pequenas, a sessão principal às vezes faz o trabalho sozinha em vez de delegar. Isso aparece como `got=(none)`, que é diferente de escolher o agente errado.

## Resultados de 2026-11-03

| Teste | Resultado |
|---|---|
| Estático | 0 falhas |
| Hook do Biome, unitário | 12 de 12 |
| Hook do Biome, integração | Disparou nos 3 caminhos: subagent em worktree, `--agent` e skill na sessão principal |
| Roteamento | 6 de 6 na primeira rodada; R1 deu `(none)` numa rodada seguinte |
| Comportamento | explore achou o componente com `file:line` · review deu `block` e achou os 2 defeitos do diff · audit achou 7 de 7 defeitos plantados e mais 10 · build adicionou o campo e o `tsc` passa |

### `results/2026-11-03-rtk-antes-depois/`

Os mesmos pedidos, no mesmo fixture, com o RTK instalado (`antes/`) e sem ele (`depois/`). O hook do RTK reescrevia `git diff` para `rtk git diff` antes da checagem de permissão, e por isso as regras de allow não casavam.

| Agente | Antes | Depois |
|---|---|---|
| review | 4 comandos negados, veredito não emitido | 0 negados, veredito `block` com os 2 defeitos |
| build | 3 negados (um `rtk read`), campo adicionado | 4 negados, nenhum do RTK (`echo` encadeado e `git stash`), campo adicionado |

Para comparar:

```bash
R=evals/results/2026-11-03-rtk-antes-depois
diff evals/fixture/base/src/features/contact/components/ContactForm.tsx $R/depois/ContactForm.tsx   # original × depois
diff $R/antes/ContactForm.tsx $R/depois/ContactForm.tsx                                            # antes × depois
less $R/depois/review-RESULTADO.md                                                                 # comandos, negações, resposta, diff
```

## Resultados de 2026-11-03: agentes FSD

| Teste | Resultado |
|---|---|
| Sonda FSD, unitário | 8 de 8. No fixture-fsd: 28 achados, iguais ao gabarito, sem alarme falso |
| Roteamento | Nenhuma troca entre FBA e FSD. S1 foi para `sliced-build`, S3 para `sliced-audit`, R3 para `frontend-audit`. Em R2, R4 e S2 a sessão principal resolveu sozinha |
| `sliced-review` | `block`. Achou o import entre features do commit (`FSD-IMP-02`) e a extração não justificada (`FSD-PLACE-01`, major). Separou os problemas antigos do arquivo como fora do escopo |
| `sliced-build` | Deixou o favorito em `pages/home` (`FSD-PLACE-01`) e rodou a sonda nos arquivos alterados, sem achados novos |
| `sliced-audit` | Achou as 28 violações e a do commit, todas confirmadas pela leitura, com o enforcement no topo do backlog. Achou também defeitos reais que não foram plantados |

Na primeira rodada, o review não conseguiu ler o `rules.md`. As skills usavam links relativos ao `SKILL.md`, e quando a skill é pré-carregada num agente esses links ficam ambíguos. As skills FSD agora usam caminhos a partir da raiz do projeto (`.claude/docs/fsd/…`).

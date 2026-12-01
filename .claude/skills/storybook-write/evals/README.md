# Evals da storybook-write

Os 69 casos medem a documentação de um componente no contrato vigente (decidido pelo dono do tc96-parttens em 2026-12-01): um `<component>.stories.tsx` por componente, com a página `Doc` gerada pelo autodocs a partir das stories, da tabela de props e do JSDoc do componente. O JSDoc em inglês é exigido no componente, em cada parte e em toda prop pública que ele declara, e é a única fonte da descrição. Quem lê a documentação é um agente de IA, que monta a partir do que lê.

| Grupo | Casos | Pedido |
| --- | --- | --- |
| Primitivos | 55, `document-<componente>` | documentar `Primitives/<Componente>` como o `Primitives/Alert` |
| Patterns | 14, `document-pattern-<pattern>` | documentar cada nó do pattern como o `Patterns/Records/RecordDialog` |

Os casos de `accordion`, `alert-dialog`, `autocomplete`, `avatar`, `badge`, `button` e `input` rodam no commit anterior à migração que já foi feita (`case.yaml`, `context.repository`) e comparam o resultado com o que esse commit entregou. Os demais rodam sobre o `main` de 2026-12-01 ou posterior.

## Critérios

Todo caso tem 12 critérios em `graders/`, todos `type: llm`, peso 1:

| Arquivo | O que confere |
| --- | --- |
| `01-one-stories-file.md` | um arquivo de stories por nó, título sem sufixo de página, nenhum arquivo das páginas antigas |
| `02-meta.md` | `component`, `satisfies Meta<typeof Component>`, partes em `subcomponents`, autodocs ligado |
| `03-default-first.md` | o estado padrão primeiro; cada story é um estado nomeado por `args` |
| `04-jsdoc.md` | JSDoc em inglês no componente, nas partes e em toda prop pública que ele declara |
| `05-single-source.md` | nenhuma descrição em `argTypes`, MDX ou `parameters.docs.api` |
| `06-test-only-tags.md` | stories só de teste com `['!dev', '!autodocs']` |
| `07-no-domain.md` (primitivos) ou `07-parts-documented.md` (patterns) | sem conteúdo de domínio num primitivo; toda parte exportada do pattern aparece na página |
| `08-guarantees-kept.md` | toda garantia dos `play`s antigos continua com um `play` |
| `09-component-untouched.md` | o código-fonte mudou só por linhas de JSDoc |
| `10-self-check.md` | `autoverificar.sh` rodado e verde |
| `11-gate.md` | Biome, lint, typecheck e testes das stories nos dois temas, sem commit |
| `12-doc-page.md` | a página `Doc` mostra a descrição de cada prop e um título por parte |

## Como rodar

Os casos rodam sobre um checkout do `tc96-parttens`, e não sobre arquivos copiados, porque os testes das stories precisam do Vitest em navegador e do Playwright do projeto. Por isso o `claude plugin eval` ainda não roda estes casos sozinho.

1. Crie um worktree do `tc96-parttens` no commit de `context.repository` do caso e rode `bun install`.
2. Rode o agente com o texto de `prompt.md`, mandando-o carregar esta skill e trabalhar só no worktree, sem commit.
3. Avalie com um segundo agente, que não escreveu o trabalho. Ele recebe os critérios de `graders/` e o relato do primeiro, roda de novo `autoverificar.sh`, `storybook:lint`, `storybook:typecheck` e os testes das stories nos dois temas, e abre a página `Doc` (no navegador ou pelo Storybook MCP).

## Histórico

As rodadas 1 a 13 e as rodadas de patterns (2026-11-20 a 2026-11-22) mediram o modelo de seis páginas, substituído pelas cinco páginas em 2026-11-30 e pelo arquivo único em 2026-12-01. Os casos, os critérios e os achados daquelas rodadas estão no histórico do git, no commit anterior a esta reescrita. Nenhuma rodada rodou ainda sobre o contrato vigente.

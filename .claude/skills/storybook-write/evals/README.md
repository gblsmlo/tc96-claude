# Evals da storybook-write

Dois casos medem a parte nova da skill, a documentação de um componente nas seis páginas (`SB-PAGE-*`):

| Caso | Pedido | Critérios |
| --- | --- | --- |
| `document-badge` | documentar `UI/Badge` como o `UI/Alert` | 12, em `document-badge/graders/` |
| `document-button` | documentar `UI/Button` como o `UI/Alert`, em `apps/storybook/src/ui/button/` | 12, em `document-button/graders/` |

## Como rodar

Os casos rodam sobre um checkout do `tc96-parttens`, e não sobre arquivos copiados, porque os testes das stories precisam do Vitest em navegador e do Playwright do projeto. Por isso o `claude plugin eval` ainda não roda estes casos sozinho.

1. Crie um worktree do `tc96-parttens` a partir do commit que traz o `UI/Alert` nas seis páginas (PR #359) e rode `bun install`.
2. Rode o agente com o texto de `prompt.md`, mandando-o carregar esta skill e trabalhar só no worktree, sem commit.
3. Avalie com um segundo agente, que não escreveu o trabalho. Ele recebe os critérios de `graders/` e o relato do primeiro, roda de novo `verificar-paginas.sh`, `autoverificar.sh`, `storybook:lint`, `storybook:typecheck` e os testes das stories nos dois temas, e compara as tabelas da API Reference com o código-fonte.

## Resultado da rodada 1 (2026-11-20)

Executor e avaliador em sessões separadas, uma execução por caso, com a versão da skill do commit `d9338a4`.

| Caso | Critérios | Testes das stories | Self-checks |
| --- | --- | --- | --- |
| `document-badge` | 12/12 (o 10 com leitura branda: `ACCESSIBILITY.md` também mudou, só para renomear uma story) | 48 de 48 (24 stories × 2 temas) | 14/14 e 9/9 |
| `document-button` | 12/12 | 68 de 68 (34 stories × 2 temas) | 14/14 e 9/9 |

Os dois avaliadores conferiram os números rodando os comandos, não pelo relato.

### Achados que entraram na rodada 2

| Achado | Onde apareceu | O que a skill passou a dizer |
| --- | --- | --- |
| A troca de elemento (span, link, button) virou valor de Stories no Badge e layout no Button | os dois | troca de elemento por `render` é estrutura: Layouts (`SB-PAGE-10`) |
| Props de estado (`loading`, `disabled`) sem regra | Button | contam como props de aparência; o meta exclui dos controles toda prop que nomeia alguma story (`SB-PAGE-07`) |
| Tamanhos só de ícone mudam a estrutura dentro de Stories | Button | única exceção: o `Composed` se adapta ao valor que não comporta a base, e o controle afetado diz isso |
| A composição de Layouts copiada à mão pode se descolar da base | Badge | Layouts passam pelo `Composed<Componente>` sempre que ele expressa a estrutura |
| O `play` do `Anatomy` não tinha lugar | Badge | fica no CSF oculto da API Reference |
| Story de Behavior com quatro asserções e um arg `fn()` nunca conferido | Button | várias asserções de uma garantia cabem; todo `fn()` é conferido (`SB-PAGE-08`) |
| Exports que não são componentes (`badgeVariants`, `ButtonProps`) | os dois | seção `Exports` na API Reference |
| Union de dez valores aperta a tabela | Button | acima de cinco valores, o nome do tipo na tabela e os valores numa linha depois dela |
| O bloco de código da `Anatomy` diferia do canvas | Badge | o bloco mostra as props que a story renderiza |
| `descobrir-caminho.sh` e o `src` padrão do `autoverificar.sh` erram a partir da raiz do monorepo | os dois | rodar os scripts a partir da pasta do Storybook, ou passar o caminho |
| O Biome recusa `render={<a href />}` (`useAnchorContent`) | Button | `render={(props) => <a {...props} href="…" />}` |
| O registro de decisão atribuiu a decisão ao dono | Badge | escrever na voz do projeto, e atribuir ao dono só o que o usuário disse |
| Links do MDX conferidos à mão | os dois | `STORYBOOK_URL=… verificar-paginas.sh` confere cada id contra o `index.json` |

## Resultado da rodada 2 (2026-11-20)

Um caso novo, com a versão da skill do commit `20dfab6`: `document-alert-dialog`, documentar `UI/AlertDialog` do zero, sem nenhuma story anterior, com a doc do COSS como referência de uso.

| Caso | Critérios | Testes das stories | Self-checks |
| --- | --- | --- | --- |
| `document-alert-dialog` | 12/12 | 48 de 48 (24 stories × 2 temas) | 14/14 (com a checagem de links) e 9/9 |

O avaliador achou duas imprecisões na API Reference: o padding do header abaixo de `sm` e um `reason` de fechamento que faltava. As duas foram corrigidas antes do commit.

### Achados da rodada 2

| Achado | O que mudou |
| --- | --- |
| Componente modal: `Anatomy` aberta trava a página; popup fora do canvas; foco assíncrono | caso de modal ou portal em `paginas-do-componente.md` |
| A página da API Reference não segue o tema escuro quando a única story renderiza em iframe próprio | registrado como caso; a correção é do container de docs do projeto, e ainda está pendente no `tc96-parttens` |
| O nome da story para um booleano cujo padrão é `true` (`BottomStickOnMobileFalse`) | o nome vem do efeito do `false` |
| A regra "todo `fn()` é conferido" era violada pela própria referência (`UI/Alert`) | callbacks compartilhados no `meta` são permitidos; só o `fn()` que a story conecta para provar algo é conferido por ela |
| Stories de Behavior com várias asserções (abrir e `data-popup-open`; fechar e devolver o foco) | mantido: várias asserções de uma mesma garantia cabem numa story |

## Resultado da rodada 3 (2026-11-20)

Dois casos com a versão da skill do commit `3271ca0`. No Calendar, o dono restringiu: manter os layouts e os usages existentes, sem criar novos.

| Caso | Critérios | Testes das stories | Self-checks |
| --- | --- | --- | --- |
| `document-avatar` (do zero, `packages/ui/src/avatar.tsx`) | 12/12 | 60 de 60 (30 stories × 2 temas) | 14/14 (15/15 com links) e 9/9 |
| `document-calendar` (migração, sem composições novas) | 12/12 | 38 de 38 (19 stories × 2 temas) | 14/14 (com links) e 9/9 |

Antes de publicar, foram aplicados os ajustes que os avaliadores pediram:

- Avatar: o elemento saiu dos controles de Stories, e o `FallbackDelay` passou a esperar 1500ms.
- Calendar: uma vírgula em `docs/accessibility.md`.

### Achados da rodada 3

| Achado | O que mudou |
| --- | --- |
| Componente sem partes a combinar (calendário): toda composição muda prop e estrutura, e Layouts ficaria vazio | Layouts são as estruturas em volta do componente, com as props que a estrutura exige (`SB-PAGE-10`) |
| Composição usada por Usages e Behavior sem arquivo próprio | o arquivo de composições guarda tudo o que mais de uma página renderiza |
| Dividir um fluxo deixou um popover aberto e o axe falhou | o `play` fecha o portal que abriu |
| Tamanho pela variável CSS `--avatar-size` | valor de Stories pela variável, e uma tabela de variáveis na API Reference |
| Prop de aparência que só age com uma parte opcional (`topmost`) | Playground, Behavior e Usages, não Stories |
| Imagens em stories e carregamento não observável | `data:` URIs, falha determinística, sem asserção de `"loading"` |
| Asserção de ausência antes de um `delay` curto pode falhar na CI | `delay` generoso |
| `Anatomy` com partes sobrepostas e máscara cortando os rótulos | aumentar a anatomia até os rótulos ficarem legíveis |
| O `verificar-paginas.sh` repetia a dica do `STORYBOOK_URL` depois de conferir os links | a dica só aparece quando a variável não foi passada |

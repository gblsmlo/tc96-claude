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
| O registro de decisão atribuiu a decisão ao dono | Badge | escrever na voz do projeto, e atribuir ao dono só o que o usuário disse; desde a rodada 5, a pedido do dono, a skill não escreve no registro de decisões, a não ser que o usuário peça, e as decisões vão para a descrição do PR |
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

## Resultado da rodada 4 (2026-11-20)

Quatro casos com a versão da skill do commit `2091ae0`, todos do zero. O `checkbox-group` não existia em `packages/ui` e entrou pelo `bun run sync:coss checkbox-group`; o avaliador confirmou que o arquivo é idêntico ao do COSS.

| Caso | Critérios | Testes das stories, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-checkbox` | 11/12 | 60 de 60 | três stories de Behavior testavam duas garantias; uma asserção de foco não podia falhar (o checkbox sempre tem sombra) |
| `document-combobox` | 10/12 | 68 de 68 | `data-size` descrito errado para um `size` numérico; seções fora da ordem da anatomia |
| `document-checkbox-group` | 12/12 | 46 de 46 | nenhuma; faltava clicar direto no item desabilitado, e a story foi acrescentada |
| `document-collapsible` | 11/12 | 42 de 42 | a API Reference dizia que o `disabled` do trigger põe `data-disabled`, mas no código ele vem da raiz |

As falhas foram corrigidas antes dos PRs (#366, #367, #368, #369). É a primeira rodada com notas abaixo de 12: os casos novos têm mais partes vindas do Base UI, e o erro passou a ser factual (o que um atributo faz, em que ordem as partes aparecem) e não de estrutura.

### Achados da rodada 4

| Achado | O que mudou |
| --- | --- |
| Uma asserção que não pode falhar (sombra sempre presente como prova de foco) | `SB-PAGE-08` exige asserções que falham quando a garantia falha; o foco se prova com `:focus-visible` |
| `data-*` presumido pelo nome da prop (`disabled` no trigger) | conferir em cada parte de onde o atributo vem; partes do Base UI leem o estado da raiz |
| Estado sem visual próprio virou valor de Stories com classes da story | não é valor de Stories; as classes da story dão layout e tipografia a uma parte sem estilo, nunca um visual de estado |
| `default*` como controle não age depois do primeiro render | a composição remonta com `key` |
| Componente que só estiliza um primitivo, sem props próprias | listar as props do papel do componente e cobrir o resto com "Also takes" |
| Tipo de callback longo estoura a coluna | nomes dos tipos na tabela, o conteúdo numa frase depois |
| `Kind` da seção Exports limitado a `function` e `type` | também `hook`, `component` e `namespace` |
| Grupo que compõe outros componentes | os filhos só no papel do grupo, com link para as páginas deles |
| Placeholder `Slot` sobre parte preenchida reprova contraste | texto simples |
| Popup não modal (combobox) | stories de apresentação fechadas, um valor `Open` em Stories, a anatomia em iframe |
| Duas estruturas (simples e `multiple`) | uma anatomia oculta por estrutura |
| Componente do COSS que falta no projeto | entra pelo jeito do projeto (`sync:coss`) antes de documentar |
| `verificar-paginas.sh` lia o `controls.exclude` numa linha só e confundia o atributo `placeholder` com conteúdo de exemplo | o exclude é lido no arquivo inteiro, e a busca de conteúdo de exemplo procura texto (`lorem`, `placeholder text`), não o atributo |

## Resultado da rodada 5 (2026-11-20)

Seis casos com a versão da skill do commit `b42b0b5`. O Date Picker não é componente: o COSS o descreve como composição de Calendar, Popover e Button, e a página documenta a composição. O `fieldset` entrou pelo `sync:coss`. Desde esta rodada, nada é escrito no registro de decisões do projeto.

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-composer` (migração) | 11/12 | 60 de 60 | dois controles de comportamento no Playground |
| `document-date-picker` (composição) | 9/13 | 52 de 52 | um controle de comportamento; `Range` igual ao `Default`; sete plays com o popup aberto; não dizia o que instalar e copiava a API do Calendar |
| `document-dialog` | 9/12 | 62 de 62 | três plays com o diálogo aberto; duas stories com duas garantias; o foco depois do botão de fechar sem teste; o `data-slot` do botão de fechar errado |
| `document-field` (migração) | 10/12 | 60 de 60 | duas stories com várias garantias; nenhum teste do `match` de uma restrição |
| `document-fieldset` | 12/12 | 30 de 30 | nenhuma |
| `document-form` | 11/12 | 46 de 46 | o foco no primeiro inválido testado com um inválido só |

As notas caíram: os avaliadores passaram a cobrar popups fechados, uma garantia por story e asserções que provam a ordem. As falhas foram corrigidas antes dos PRs (#370 a #375). No Date Picker, o comando de instalação pedido pelo critério (`shadcn add @coss/...`) colidia com a regra de não citar a origem; a página passou a nomear os itens sem comando, e o caso de composição diz isso.

### Achados da rodada 5

| Achado | O que mudou |
| --- | --- |
| Props de comportamento como controles do Playground | `SB-PAGE-06`: textos, aparência, estado, partes e troca de elemento; comportamento é Behavior |
| Valor de Stories igual ao `Default` (modo sem seleção, posição só no celular) | `SB-PAGE-07`: o valor precisa parecer diferente no viewport padrão |
| Composição sem módulo próprio | caso próprio: o que instalar, só as props usadas, link para as páginas das partes |
| Prova de ordem com um candidato só | dois candidatos ou mais |
| Prop que só remove uma parte | Playground e Layouts |
| Submit nativo recarrega o iframe, Usages que mudam a apresentação, elementos inertes fora do modal, conteúdo para rolar, parte que só aparece num estado, objetos de configuração, exceção de acessibilidade com escopo, timeout do gate sob carga | um caso para cada em `paginas-do-componente.md` |

## Resultado da rodada 6 (2026-11-20)

Cinco casos com a versão da skill do commit `33f048b`. O Label não tinha stories e foi criado do zero; o Menu substituiu as 15 páginas por parte e o `menu-api.ts` por uma página MDX.

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-input` (migração de três arquivos) | 12/12 | 70 de 70 | nenhuma; notas: exceção do axe que deixou de checar o escuro, razão de contraste não medida, duas asserções a mais, textos de demo nos Usages |
| `document-input-group` (migração) | 10/12 | 80 de 80 | seções fora da ordem da anatomia; onde cai o `className`, a regra de borda descrita por paráfrase; `AlignPlacesAddon` com asserções que não falham; asserções sobre atributos que a própria story escreve |
| `document-kbd` (migração) | 12/12 | 28 de 28 | nenhuma; nota: asserções sobre `aria-*` que a própria story escreve |
| `document-label` (do zero) | 11/12 | 46 de 46 | duas stories com duas garantias; nota: `element` nos controles de Stories, story que testava o navegador |
| `document-menu` (migração com MDX por parte) | 10/12 | 72 de 72 | 13 plays com o menu aberto; duas stories com duas garantias; `inset={false}` documentado como se não indentasse |

As falhas foram corrigidas antes dos PRs (#378 a #382). O Menu revelou um defeito do componente, fora do escopo: `inset={false}` ainda indenta, porque `data-inset="false"` casa com `data-inset:`. A página diz isso e as composições passam `inset || undefined`.

### Achados da rodada 6

| Achado | O que mudou |
| --- | --- |
| Componente sem prop de aparência ou estado (Kbd, Label) | Stories só com `Default`, sem `controls.exclude`; o script deixou de exigir o exclude com uma story só |
| Troca de elemento: SB-PAGE-06 dizia "quando existe", a tabela "se útil" | as duas dizem: controle do Playground quando o componente aceita `render`, Layouts, e fora dos controles de Stories |
| Asserção sobre o que a story escreve ou sobre comportamento nativo do navegador | caso próprio: não é garantia do componente |
| Popup modal aberto por um play (menu) | o caso de popup fechado vale para qualquer popup, com um `Escape` por nível |
| Popup cuja aparência está dentro dele (menu) | Stories começam abertas e não modais; Behavior renderiza fechado |
| Props de posição (`side`, `align`) | controles do Playground, não valores de Stories |
| Padrão do consumidor na página de um primitivo (contador, botão de limpar) | composição única em `<component>-layouts.tsx`, usada por Usages e Behavior |
| Exceção do axe herdada | só fica se a story falha sem ela, com escopo na parte e no tema, e registrada no documento de acessibilidade |
| `data-x={bool}`, parte que envolve o elemento, condição estrutural de classe | um caso para cada em `paginas-do-componente.md` |
| Anel de foco com `box-shadow` em transição, moldura da anatomia que corta o placeholder | um caso para cada |
| O link do MDX só é checado com `STORYBOOK_URL`; worktree isolado recusa heredoc | Step 5 do SKILL.md diz os dois |

## Resultado da rodada 7 (2026-11-20)

Seis casos com a versão da skill do commit `9b0d3b9`, todos do zero. O Preview Card entrou pelo `sync:coss`. Desta rodada em diante, as correções pedidas pelo avaliador voltam ao executor que escreveu o código, e eu confiro as checagens antes do PR.

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-pagination` | 9/12 | 46 de 46 | seções fora da ordem da anatomia e `render` descrito errado; `pageCount` como controle; story de ordem nativa do Tab, asserções sobre `href` escritos pela story |
| `document-popover` | 11/12 | 50 de 50 | `data-pressed`, `data-disabled` do `PopoverClose` e a condição do trap de foco errados |
| `document-preview-card` (`sync:coss`) | 10/12 | 44 de 44 | motivo `trigger-press` que o componente não emite, fechamento por blur e atributos do posicionador; `SharedPopupFollowsTrigger` falhava nos dois temas por causa do cursor no canto do canvas |
| `document-progress` | 12/12 | 44 de 44 | nenhuma; notas: `Indeterminate` sem aparência própria em Stories, `fn()` do callback da própria story |
| `document-radio-group` | 11/12 | 86 de 86 | sete stories com várias garantias; notas: tipo `any` escondido, `required` do `Radio`, Usages copiando as composições |
| `document-scroll-area` | 9/12 | 56 de 56 | `ScrollbarGutter` igual ao `Default`; story que media a própria altura, stories com duas garantias; rolar pelo teclado sem garantia |

As falhas foram corrigidas antes dos PRs (#383 a #388).

### Achados da rodada 7

| Achado | O que mudou |
| --- | --- |
| Popup não modal cujo gatilho não tem aparência (popover, preview card) | caso próprio: Stories começam abertas e o estado fechado não é valor de Stories; o caso do combobox ficou para gatilhos com aparência |
| Popups abertos por hover em plays | tempos de espera generosos, `delay` curto fora da story do atraso, `waitFor` para visibilidade; gatilhos longe do canto superior esquerdo, onde o cursor real fica |
| `layout: 'centered'` não vale no vitest | asserções de posição levam moldura própria |
| Prop numérica cujos valores são estados (progress), `null` como estado | casos próprios: os estados viram valores de Stories, prop que muda o sentido do estado sai dos controles, booleano mapeado para `null` |
| Componente que renderiza as próprias partes (scroll area) | `Anatomy` com um slot e a árvore de partes em bloco de código; a quantidade de conteúdo é o controle |
| Contagem de partes repetidas como controle | um booleano para um conjunto fixo, arranjos em Layouts |
| Comportamento nativo (teclas rolando, ordem do Tab em links) | testar o que o componente faz e dizer a parte nativa na API Reference |
| "Escondido da tecnologia assistiva" provado só pelo atributo | `isInaccessible` ou consulta por papel |
| Clique antes de passo de teclado, `data-scrolling` por script | um caso para cada |
| Tipo `any` real na tabela de props, estado sem aparência (`readOnly`) como controle | a regra de tipos admite `any` real com o que fazer; o caso de estado sem aparência separa o que o leitor pode testar no canvas |

## Resultado da rodada 8 (2026-11-21)

Seis casos. O Select é migração, o Slider entrou pelo `sync:coss` e o resto foi feito do zero. A R9 começou antes do fim desta rodada, enquanto ela estava na fase de correções.

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-select` (migração) | 10/12 | 80 de 80 | papel e atributos do separador, seções fora da ordem da anatomia; stories com várias garantias e um teste de posição que não falharia sem moldura |
| `document-segmented-control` | 11/12 | 60 de 60 | story que conferia `aria-current` e `href` escritos pela story; o contraste dos itens inativos (2,91:1 e 3,19:1) é do componente e ficou como decisão do dono |
| `document-separator` | 11/12 | 30 de 30 | asserções de classe escrita pela story e de largura que vinha do flex do pai; Layouts que repetiam a base |
| `document-sheet` | 10/12 | 82 de 82 | 15 plays terminavam com o sheet aberto (renderizado com `defaultOpen`) |
| `document-skeleton` | 10/12 | 34 de 34 | formas inventadas por `className` como valores de Stories; sincronia nativa de animações como garantia; sentido da varredura errado (medido e corrigido) |
| `document-slider` (`sync:coss`) | 11/12 | 66 de 66 | stories com duas garantias, asserções de desabilitado que nunca falhariam, vertical não provado, sincronia escrita pela story |

As falhas foram corrigidas antes dos PRs (#389 a #394).

### Achados da rodada 8

| Achado | O que mudou |
| --- | --- |
| Popup aberto no fim do play porque a story o renderiza com `defaultOpen` (sheet) | o caso de popup fechado vale também para o que a story renderiza aberto |
| Componente cuja aparência é só `className` (skeleton, spinner) | Stories só com `Default`; o Playground pode mapear para classes |
| Prop de aparência que exige outra estrutura (separador vertical) | `Composed` adapta a estrutura e o controle diz isso |
| Itens repetidos com textos | texto vazio deixa o item só com ícone, nunca o remove |
| O componente reprova contraste em toda story | exceção com escopo na parte, razões registradas, e a decisão de corrigir fica com o dono, dita no PR |
| Exceção herdada que falha nos dois temas, `data-slot` substituído sob `render`, `toBeDisabled` em controles `span`, asserção que depende do tema, viewport 1200×900 do vitest | um caso para cada |

## Resultado das rodadas 9 e 10 (2026-11-21)

Dez casos. O Toast é migração; o resto foi feito do zero. As duas rodadas se sobrepuseram para poupar tempo, e a máquina (13 GB, 4 núcleos) ficou sobrecarregada: a sessão caiu duas vezes com mais de dez agentes rodando vitest ao mesmo tempo. Depois disso o limite passou a ser de cerca de cinco agentes simultâneos, e os servidores passaram a ser parados pelo PID.

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-spinner` | 11/12 | 34 de 34 | story que só provava `aria-hidden` escrito pela story; a página ignorava o `loading` do Button; faltava Layouts |
| `document-switch` | 12/12 | 68 de 68 | nenhuma; notas: tamanho inventado por `--thumb-size` em Stories, `:focus-visible` nativo, orientação switch/checkbox contraditória |
| `document-table` | 9/12 | 50 de 50 | `data-variant` lido por todas as partes (falso); sem controle de elemento apesar do `render`; `thead`/`tbody`/`tfoot` sem garantia |
| `document-tabs` | 11/12 | 74 de 74 | quatro stories com várias garantias; contraste das abas inativas igual ao do SegmentedControl, decisão do dono |
| `document-textarea` | 11/12 | 64 de 64 | Enter nativo como garantia, validação agrupada; `rows` dependente de `field-sizing` |
| `document-toast` (migração) | 9/12 | 74 de 74 | `limit` ancorado, `alertdialog` de alta prioridade; 9 plays terminavam com toast aberto; item 4 do script como falso positivo |
| `document-toggle` | 10/12 | 46 de 46 | faltava garantia do toggle só com ícone nomeado; `:focus-visible` nativo |
| `document-toggle-group` | 11/12 | 66 de 66 | stories agrupadas, teclas nativas, callback da própria story, story vazia; `Vertical` que dependia de `flex-col` da composição |
| `document-toolbar` | 10/12 | 74 de 74 | seções fora da ordem da anatomia, `focusableWhenDisabled` do input; seis stories agrupadas; item desabilitado sem aparência é decisão do dono |
| `document-tooltip` | 10/12 | 56 de 56 | `sideOffset`, atributos do viewport, motivo `"none"`; stories agrupadas, posição só com o lado padrão |

As falhas foram corrigidas antes dos PRs (#395 a #404).

### Achados das rodadas 9 e 10

| Achado | O que mudou |
| --- | --- |
| Componente que outro já renderiza (Spinner no `Button loading`) | a página aponta para essa API e o Usage a usa |
| Fato que depende do navegador (`field-sizing`) | a página diz onde vale |
| `render` que só chega a um invólucro (container da tabela) | a troca de elemento escolhe o elemento do invólucro |
| Regra de lint contra regra do axe | um `biome-ignore` com motivo, avisado no PR |
| Componente imperativo com manager (toast) | adiciona no mount com id fixo e `timeout: 0`; Behavior fecha tudo; tabela `Method` para os métodos |
| Desabilitado sem aparência porque o item continua focável | a página diz o que estilizar e o PR avisa o dono |
| `Anatomy` em iframe próprio na página de docs | as checagens e o fechamento vão para outra story oculta |
| Prop de aparência que só age com outro arg (`orientation` só com `outline`) | o caso existente passou a cobrir outro arg |
| Clique em elemento com `pointer-events: none`, ler valores no vitest, matcher sem tipo, parar servidor pelo PID, tipos `context` e `constant` em Exports | um caso para cada |
| `autoverificar.sh` reprovava `title:` com template fora de arquivo de story | o item 4 só olha `*.stories.*` |

## Resultado das rodadas 11 e 12 (2026-11-21)

Nove casos, de uma lista de 19 que o dono passou; os outros dez já estavam nas seis páginas. Context Menu e Group são migrações. Drawer, Frame e OTP Field entraram pelo `sync:coss`. A partir desta rodada, o executor não acrescenta exceção do axe para contraste do próprio componente: ele para e relata, porque o dono escolheu corrigir no componente com `muted-foreground/96` (PR #405).

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-command` | — | bloqueado | o `CommandShortcut` reprova contraste (3,14:1 e 3,29:1); a troca para `/96` em `command.tsx` e a volta da exceção foram negadas pelo sistema de permissões, e o caso espera a decisão do dono |
| `document-context-menu` (migração) | 11/12 | 80 de 80 | item desabilitado descrito como "não destacável" (Base UI o mantém focável); o mesmo erro estava no `UI/Menu` e foi corrigido junto |
| `document-drawer` (`sync:coss`) | 10/12 | 114 de 114 | ordem da anatomia, padding do inset, motivos de fechamento; uma checagem de "continua aberto" que passava durante a transição; um Usage com scroll area que falhava no axe sob carga |
| `document-empty` | 11/12 | 54 de 54 | faltavam garantias das partes, do texto, do papel e de uma ação alcançável; o `EmptyMedia` repete props em dois elementos (defeito do componente, avisado no PR) |
| `document-frame` (`sync:coss`) | 10/12 | 32 de 32 | stories agrupadas, aninhamento escrito pela composição; faltava a garantia de landmarks |
| `document-group` (migração) | 11/12 | 58 de 58 | story de "só filhos com slot se juntam" que não falharia (o seletor `*:` só pega filhos diretos) |
| `document-meter` | 11/12 | 50 de 50 | `NaN` vira `min` não provado com `min` 0; stories agrupadas; texto calculado pela story |
| `document-number-field` | 11/12 | 72 de 72 | stories agrupadas, passos testados só com `step` 1, atributos escritos pela story |
| `document-otp-field` (`sync:coss`) | 10/12 | 70 de 70 | fatos de `disabled`, `data-invalid`, `required` e `inputmode`; story que testava a verificação feita pela própria story |

As falhas foram corrigidas antes dos PRs (#406 a #413). O Command fica sem PR até a decisão do dono.

### Achados das rodadas 11 e 12

| Achado | O que mudou |
| --- | --- |
| Defeito do componente achado ao documentar | documentar como está, não travar com teste, avisar no PR |
| Contraste reprovado nas classes do próprio componente | parar e relatar; o dono decide (no tc96-parttens, `/96`) |
| Parte que renderiza landmark (`header`, `footer`) | documentar quando é landmark; provar pelo axe, porque as consultas por papel ignoram a regra de seção |
| Popup sempre modal cujo `defaultOpen` não tem posição útil (context menu) | abrir pelo evento real no mount, com prop própria (`openOnMount`) |
| Item de menu desabilitado | continua focável pelas setas |
| Gestos (swipe, snap points) | `userEvent.pointer` com `coords`, e sempre o par "aqui fecha / ali não" |
| Foco ao abrir varia por componente, `<a>` dentro de close vira botão, Usage modal fica aberto, scroll area em popup animado | um caso para cada |
| Partes em par, prop de configuração com valores abertos, partes que ignoram `children`, rótulo que nomeia o primeiro slot | um caso para cada |
| Seletores de filho direto, nome de arquivo que colide, PID do servidor em `bunx … &` | um caso para cada |

## Resultado da rodada 13 (2026-11-21)

Os cinco componentes da lista do COSS que faltavam. O dono liberou o `/96` no `CommandShortcut`, e o Command saiu do bloqueio. Accordion entrou pelo `sync:coss`. A partir desta rodada a skill descreve o processo inteiro em 14 passos (`SKILL.md` § 7.0 e `Order of work` em `references/paginas-do-componente.md`), com a revisão independente como passo 13.

| Caso | Critérios | Testes, depois das correções | Falhas do avaliador |
| --- | --- | --- | --- |
| `document-command` | 9/12 | 82 de 82 | altura das linhas (`min-h` não é a altura), `data-nested` do viewport, lista de motivos de fechamento incompleta, `Command` descrito como alias; 10 plays deixavam o diálogo aberto; faltava a garantia de foco preso. A correção expôs o shortcut na linha destacada no escuro (4,31:1 com `/96`), resolvido com `in-data-highlighted:text-muted-foreground` (4,57:1) |
| `document-accordion` (`sync:coss`) | 10/12 | 66 de 66 | tabelas de atributos incompletas (`data-closed`, `data-disabled`, `data-orientation` do painel), `disabled` do item combinado com o da raiz, `data-hidden`; Tab nativo e atributo no lugar de `isInaccessible`. O critério "setas movem entre triggers" estava errado: o Base UI 1.8.0 tirou isso |
| `document-autocomplete` | 10/12 | 74 de 74 | `name` vai no input visível, o separador é `presentation`; stories agrupadas, nome e status escritos pela story |
| `document-breadcrumb` | 10/12 | 46 de 46 | `fn()` sem asserção, nome e `type` escritos pela story, teste que travava o defeito do "More"; faltava alcance por teclado |
| `document-card` | 10/12 | 58 de 58 | regra do tema e classes da story testadas como garantia; faltava alcance por teclado e as partes do `CardFrame` |

As falhas foram corrigidas antes dos PRs (#414 a #418).

### Achados da rodada 13

| Achado | O que mudou |
| --- | --- |
| O mesmo tipo de falha volta em quase todo caso (atributos incompletos, asserção do que a story escreve, popup aberto, falta de teclado) | o processo virou 14 passos com critério de término, e o passo 3 manda ler a primitiva na versão instalada antes de escrever a API |
| Contraste: as linhas antigas mandavam criar exceção do axe | trocadas pela correção no componente com o modificador de opacidade, aprovada pelo dono; conferir toda superfície, inclusive a linha destacada no escuro |
| Comportamento que a primitiva tirou (setas do accordion) | testar e documentar o real |
| Classes `disabled:` mortas em parte que continua focável; atributo vazado (`data-value`) | defeito do componente: documentar e avisar |
| Botão de ícone sem nome que o consumidor pode passar | passar o nome nas stories, dizer na página, avisar; não é parada |
| Parte opcional em duas formas, props iguais em muitas partes, segunda estrutura | um caso para cada |
| `useHeadingContent`, elemento `display: none`, status assíncrono, consulta de filtro que casa demais, play de lista dentro de diálogo | um caso para cada |


## Resultado das rodadas de patterns (2026-11-21/22)

Os grupos de patterns do `tc96-parttens` passaram para as seis páginas, um PR por grupo, cada um com revisão independente. A skill ganhou a referência `references/estrutura.md` (árvores de arquivos de um componente, de um nó com dois componentes raiz e de um pattern com nós filhos), os casos de julgamento abaixo e a correção dos dois scripts. Os casos de entrada ficaram nas pastas `evals/document-pattern-*`.

| Grupo | PR | Observação |
| --- | --- | --- |
| Action Bar | #419 | |
| Checklist | #420 | |
| Chat | #421 | |
| Collection | #422 | raiz e `layouts/<layout>/`; usages em `usages/` sob um título |
| Flow | #423 | |
| Editable | #425 | |
| Pagination | #427 | dobrado no Collection |
| Properties | #429 | fecha o #424; raiz com as partes compartilhadas e `display/<display>/` |
| Records | #431 | `dialog/` com dois componentes raiz; `group/` com Layouts de conteúdo real |
| Surfaces | #432 | |
| Toolbar | #433 | |
| Widgets | #434 | raiz com as partes compartilhadas e um nó por família |
| Wizard | #435 | |
| Rich Text Editor | #436 | |

### Achados das rodadas de patterns

| Achado | O que mudou |
| --- | --- |
| `biome check --write --unsafe` apaga import que um `play` ainda usa, e sem tsc ninguém vê até o CI | caso: rodar sem `--unsafe` |
| Meta do API Reference oculto com `component: X` e `satisfies Meta<typeof X>` faz as stories só de render falharem no typecheck (args obrigatórios) | caso: `satisfies Meta` sem `component`, ou os `args` obrigatórios no meta |
| Dois componentes raiz no mesmo nó | caso: Stories e Behavior do segundo em arquivos de mesmo título em `stories/` e `behavior/`; nomes de export únicos, porque o id vem do título e do export |
| Várias telas de Usage num arquivo só | caso: `usages/` sob um título; cada tela mantém o `render` nomeado para o painel Code |
| Partes compartilhadas por vários patterns ou displays | caso: documentar uma vez no nó raiz e linkar dos filhos |
| Combinação que o pai já renderiza (Action Bar dentro do Collection) | regra do pai: fica nas páginas do pai; o filho documenta só o que é dele e linka |
| Layouts com conteúdo real (Records Group) | caso: cada apresentação antiga vira uma story de Layouts, sem renderizar a composição base |
| Popup sem `open`/`defaultOpen` que a story de apresentação precisa mostrar aberto | caso: abrir no mount com a sequência real de ponteiro, depois de um tick; `element.click()` não abre o trigger do popover do Base UI |
| Play que fecha o popup e consulta dentro dele corre contra a animação de saída | caso: consultar antes de fechar, ou `waitFor` o elemento sumir |
| Bandeira SVG inline com `<title>` põe texto no `textContent` | caso: asserir pelo nome acessível |
| `mocked(args.onX)` não passa no tipo estrito quando a prop é opcional | caso: helper de cast |
| Modal controlado que precisa ficar aberto no Behavior | caso: só com `open` fixo na story (como o `UI/Dialog`); os outros plays fecham o que abrem |
| Play de fluxo do consumidor (tela que ordena, filtra, responde com estado próprio) | ficam só as garantias do pattern; o resto vai para o PR, e a tela fica em Usages com play leve |
| Contraste reprovado nas classes do componente | corrigido no componente com o modificador de opacidade, nunca no token nem com exceção do axe |
| Trabalho escrito sem rodar teste | caso: ler o código do componente para cada consulta, papel, nome e `data-*`, e conferir os imports de `storybook/test` |
| O navegador do CI travou com 232 arquivos por runner e, depois, com 448 | o CI passou a 3 shards e depois a 5 |
| Máquina compartilhada | no máximo 2 agentes, um vitest por vez, um tema por execução, `--maxWorkers=2`, nenhum Storybook ocioso |
| Escritores no Sonnet, sem `tsc`, teste ou Storybook; o CI como verificador | a revisão lê o código; o que o CI achar volta para o escritor |
| `verificar-paginas.sh` só via `usages.stories.tsx` e `behavior.stories.tsx` | aceita `usages/` e `behavior/`, soma os plays e ignora subpastas que são nós filhos |
| `autoverificar.sh` lia qualquer `.ts` (um helper `const metaOf` dava falso positivo) e marcava `argTypes` só com `control: false` | itens 1 e 2 só leem `*.stories.*`; o item 5 aceita entradas que só desligam o controle |

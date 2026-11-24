---
titulo: Storybook - Páginas de Componente
Link: https://storybook.js.org/docs/writing-docs/mdx
tags:
  - storybook
  - documentacao
  - design-system
  - agent-context
source: "Documentação oficial do Storybook — MDX, Autodocs, Tags, Naming, Doc blocks, Interaction testing"
verificado-em: 2026-11-20
---

# Storybook — Páginas de Componente

> Satélite de [Storybook](storybook.md). Cobre **como um componente de design system é documentado de ponta a ponta**: em quais páginas, em que ordem, o que cada uma pode conter, o que a separa das outras e como cada story se escreve. As regras de cada arquivo de story continuam em [Storybook - Stories e Args](storybook-stories-e-args.md); as da página gerada, em [Storybook - Docs e Autodocs](storybook-docs-e-autodocs.md).
>
> **Vale nos dois caminhos de framework.** Os exemplos escrevem `@storybook/react-vite`; sob [Storybook - TanStack React](storybook-tanstack-react.md), troque o import.
>
> **Modelo de 2026-11-23, decidido pelo dono.** A página `Stories` saiu, porque o nome era ambíguo e repetia o que o Playground já mostra; `Layouts` passou a significar as formações do componente, e `Behavior` testa essas formações. No mesmo dia, o dono separou os estados em dois tipos: o que só muda a aparência é controle do Playground, e o que troca as partes (um skeleton, um corpo de erro) é um eixo de cada formação (§ 3.3.1). Referência viva: `Patterns/Records/RecordDialog` em `tc96-parttens` (`apps/storybook/src/patterns/records/dialog/`). O `UI/Alert` e os componentes documentados antes dessa data seguem o modelo de seis páginas até migrarem.

---

## 1. O problema que a estrutura resolve

A página gerada pelo autodocs junta numa coisa só o contrato, a demonstração, os estados e os testes. Três sintomas aparecem cedo:

- **A página não diz o que importa.** O autodocs mostra só as props da raiz como o TypeScript as vê. Nada sobre as outras partes, os atributos `data-*` nem como as partes se organizam.
- **Teste escondido em demo.** Uma story de apresentação com `play` reexecuta asserções a cada abertura e mistura aparência com garantia.
- **Stories que se sobrepõem.** "Variante", "composição" e "exemplo" sem critério viram páginas que mostram a mesma coisa, e a mesma formação aparece copiada em vários exemplos.

A resposta é **uma página por pergunta**, e uma relação fixa entre elas: Layouts dá as formações, Behavior prova o que elas garantem, e cada Usage preenche uma formação com conteúdo real.

## 2. As cinco páginas

| Ordem | Página | Pergunta | Arquivo | Muda entre as stories |
| --- | --- | --- | --- | --- |
| 1 | `API Reference` | O que posso importar, passar e estilizar? | `api-reference.mdx` + `api-reference.stories.tsx` | — (MDX) |
| 2 | `Playground` | O que acontece se eu mudar isto? | `playground.stories.tsx` | — (uma story) |
| 3 | `Layouts` | Em que formações o componente se organiza? | `layouts.stories.tsx` | a formação |
| 4 | `Behavior` | O que cada formação garante? | `behavior.stories.tsx` | a garantia testada |
| 5 | `Usages` | Como uma formação lê com conteúdo real? | `usages.stories.tsx` | o caso real |

Os arquivos ficam numa pasta que espelha o título. Os títulos são `<Camada>/<Componente>/<Página>`. A ordem fica no `storySort` do `preview` (§ 7).

Arquivos de apoio, na mesma pasta, quando há o que guardar:

| Arquivo | Guarda | Usado por |
| --- | --- | --- |
| `<componente>-controls.ts` | args, valores padrão e `argTypes` do Playground | `Playground` |
| `<componente>-layouts.tsx` | o `Composed<Componente>` e uma composição por formação, cada uma com os seus estados estruturais | `Playground`, `Layouts`, `Behavior` |
| `<componente>-variants.ts` | as listas de valores (`alertVariantNames`) e de estados estruturais (`listRowStates`) | todos |
| `<componente>-frame.tsx` | o decorator de largura | todos |

### 2.1 Regras — `SB-PAGE-01` a `SB-PAGE-03`

| ID | Regra |
| --- | --- |
| `SB-PAGE-01` | Um componente de design system **MUST** ser documentado nas cinco páginas da § 2, sob o próprio nó, na ordem da tabela. `Layouts` sempre existe, com pelo menos o `Default`. |
| `SB-PAGE-02` | Todo arquivo de story do componente **MUST** ter `'!autodocs'`: o MDX substitui a página gerada, e o Storybook desaconselha os dois para o mesmo componente. |
| `SB-PAGE-03` | Cada página **MUST** responder só à sua pergunta. Uma story que caberia em duas está no lugar errado ou deve virar duas (§ 5). |

## 3. O que cada página contém

### 3.1 API Reference

Um MDX **anexado** (`<Meta of={ApiReferenceStories} name="API Reference" />`) a um CSF oculto titulado `<Camada>/<Componente>/API Reference`, com `tags: ['!autodocs', '!dev']`.

- **Por que anexado:** a documentação do Storybook só mostra os doc blocks com um `Meta` anexado.
- **Por que o `name` igual ao nó:** a barra lateral mostra um item só, `API Reference`, sem um `Docs` aninhado. Verificado no navegador em 2026-11-20.
- **Por que `!dev`:** as stories do CSF oculto (a `Anatomy`) saem da barra lateral, mas continuam renderizáveis pelo `<Canvas>` do MDX e continuam no runner, então o axe cobre o que a página mostra.

Conteúdo, nesta ordem:
1. Título.
2. Uma ou duas frases do que é e quando usar.
3. Links para as outras páginas, com o `Default` de Layouts.
4. `Import`.
5. `Anatomy`: o `<Canvas>` da story oculta mais o código.
6. Uma seção por parte: a frase de abertura, a tabela de props, a linha "Also takes every prop of …", a tabela de atributos e fatos que as tabelas não mostram.
7. `Accessibility and theme`.

O que **não** entra na API Reference:
- **O Playground.** Ela só o linka.
- **Exemplos.** Eles vão para `Layouts` e `Usages`.
- **Comparações com a origem.** Nada de COSS, shadcn ou "este workspace mudou": a página descreve o componente como ele é.

O modelo e as regras de escrita estão em `skills/storybook-write/assets/api-reference.template.mdx` e na skill.

### 3.2 Playground

Uma story só, exportada como `Playground` num arquivo titulado `<Camada>/<Componente>/Playground`. É o único lugar para experimentar valores: não há página que mostre cada valor de prop como story.

**Os args não são as props do componente, e sim o que o leitor quer mudar:**
- **Os textos.** Um texto vazio remove a parte.
- **As props que mudam a aparência** e as de estado que só mudam a aparência (`disabled`, um `pending` que desabilita e mostra um spinner).
- **O estado estrutural**, um controle `state`, quando o componente tem um (§ 3.3.1).
- **Um booleano por parte opcional.**
- **A troca de elemento**, quando o componente aceita `render`.

O `render` é o `Default` de Layouts. Cada arg ganha uma entrada em `argTypes`, com `control` e uma `description` de uma linha: é a exceção prevista a `SB-CSF-08` e `SB-DOC-02` (§ 6). Não há `play`.

### 3.3 Layouts

Uma story por **formação**: a organização das partes e do conteúdo que um consumidor escolhe como um todo (propriedades em linha, propriedades em linhas, seções recolhíveis, título sobre um corpo de texto).

- **`Default` vem primeiro e sempre existe.** É a composição base: o título e a descrição do componente, e nada mais no corpo. É também o `render` do Playground.
- **Um corpo que só organiza campos para um caso não é formação.** Um diálogo "Select duration", com dois selects de horário e atalhos de duração, é uma Usage sobre o `Default`: os campos são do caso, não do componente. Uma formação só ganha Layout quando serve a mais de um caso.
- **Ligar ou desligar uma parte não é formação.** Tirar o ícone, o botão de cancelar ou a descrição é um controle do Playground, e a garantia de que a parte some é de Behavior.
- **Trocar o elemento (`render` com um `a`) não é formação.** É um controle do Playground e uma garantia de Behavior.
- O conteúdo é neutro e vem de um domínio só para todas as formações do componente, o mesmo do Playground. Dado real é de Usages.
- Num componente sem partes a organizar (um calendário), as formações são o que fica em volta dele: dentro de um popover, ao lado de um painel de presets. As props que a formação exige vêm junto (`mode="range"`).
- Cada formação mora em `<componente>-layouts.tsx` e passa pelo `Composed<Componente>` quando ele a expressa (o corpo entra como `children`), para não se descolar da base.
- Sem `play`. O único controle permitido é o `state` (§ 3.3.1).

O que **não** é formação, e onde fica:

| O que muda | Exemplo | Onde fica |
| --- | --- | --- |
| um valor de prop de aparência | `variant`, `size` | controle do Playground e uma story de Behavior por valor não padrão |
| um estado que mantém as partes | `disabled`, um `pending` que desabilita e mostra um spinner | controle do Playground e uma story de Behavior para `true` |
| uma parte ligada ou desligada | sem ícone, sem ações | booleano do Playground e uma garantia de Behavior |
| a troca de elemento | `render` com um `a` | controle do Playground e uma garantia de Behavior |
| um estado que troca as partes | um `loading` com skeleton, um corpo de erro, `empty` | eixo de cada formação (§ 3.3.1) |

#### 3.3.1 Estados estruturais

Um estado é **estrutural** quando muda quais partes aparecem ou onde elas ficam: um skeleton que imita as partes, um erro que troca o corpo por mensagem e ação, um vazio. Um estado que mantém as partes e só muda a aparência é um valor de aparência, e segue a tabela acima.

- **O estado é do componente.** Ele só existe se o componente o oferece (uma prop `loading`, uma parte `ListRowSkeleton`). A story nunca inventa um skeleton ou um corpo de erro que o componente não tem.
- **O estado é um eixo da formação, não uma formação.** Cada formação em `<componente>-layouts.tsx` recebe `state` (`'ready' | 'loading' | 'error' | …`) e monta a estrutura de cada estado junto dela, porque o skeleton de uma formação imita as partes dessa formação e muda quando ela muda.
- **Em Layouts, um controle.** Cada story de formação expõe só o controle `state`, com `ready` como padrão. O leitor vê n formações × m estados sem n × m stories.
- **No Playground, o mesmo controle**, sobre o `Default`.
- **Em Behavior, uma story por par formação × estado em que a estrutura do estado difere** (`LoadingTrailingPropertiesKeepsThreeSlots`). Um estado com a mesma estrutura em todas as formações (um spinner no centro) ganha uma story só, sobre o `Default`.
- **A API Reference** mostra cada estado estrutural no `Anatomy` quando ele traz partes próprias (um `LoadingAnatomy` oculto).

### 3.4 Behavior

- Uma story por garantia, nomeada por ela, cada uma com `play` de `storybook/test`. Várias asserções sobre a mesma garantia cabem numa story; duas garantias, não.
- **Toda story renderiza uma formação de Layouts**, importada de `<componente>-layouts.tsx`: o teste confere exatamente o que o catálogo mostra. A story escolhe a formação que exercita a garantia, com os args que a garantia pede. Um harness (botões de reabrir ou desmontar) envolve a formação, nunca a substitui.
- **Cada valor não padrão de uma prop de aparência ganha uma story** que prova o contrato do valor: o `data-*` que ele põe e o efeito medido (a largura de um tamanho, a classe de uma variante). O axe dessa story mede o contraste do valor em todos os temas, papel que a página `Stories` cumpria.
- **Cada estado estrutural ganha uma story por formação em que a sua estrutura difere** (§ 3.3.1), com a formação e o `state` como args. Ela prova as partes do estado (o número de linhas do skeleton, o skeleton escondido da tecnologia assistiva, a ação do erro), e o axe a cobre em todos os temas.
- Os callbacks são args `fn()`; um `fn()` que a story conecta para provar algo é conferido pelo `play` dela.
- O `play` que testa o `Anatomy` fica no CSF oculto da API Reference; é a única garantia que não mora em Behavior.

### 3.5 Usages

- Um caso real por story: o registro ou a tarefa que o consumidor constrói, com mensagens e dados do produto, nunca "Lorem" nem "Heads up!".
- **Cada Usage nomeia a formação que preenche**, com um link para a story de Layouts. Um caso cujo corpo só organiza campos preenche o `Default`.
- Uma Usage nunca traz uma formação que Layouts não tem: se um caso precisa de uma formação nova que serve a mais de um caso, ela entra em Layouts antes.
- Dois casos com o mesmo registro e a mesma formação são a mesma Usage.
- Um `play` leve que confere que o conteúdo está lá basta, e deixa a story como renderizou.

### 3.6 Regras — `SB-PAGE-04` a `SB-PAGE-12`

| ID | Regra |
| --- | --- |
| `SB-PAGE-04` | A API Reference **MUST** ser um MDX anexado a um CSF `<Camada>/<Componente>/API Reference` com `'!autodocs'` e `'!dev'`, com `name="API Reference"`. A `Anatomy` **MUST** morar nesse CSF. |
| `SB-PAGE-05` | A API Reference **MUST** descrever o componente como ele é: tabela de props com `Prop`, `Type`, `Default` e `Description`, a linha "Also takes", e a tabela de atributos `data-*`. Comparação com a origem e Playground embutido **NEVER**. |
| `SB-PAGE-06` | O Playground **MUST** ser uma story só, com o nome do nó, renderizando o `Default` de Layouts. Seus controles são textos, props de aparência e de estado, o `state` quando o componente tem estado estrutural, um booleano por parte opcional e, quando o componente aceita `render`, a troca de elemento, cada um com `argTypes.description`. Prop de comportamento sem efeito visível (`submitOnEnter`, `closeOnSelect`) **NEVER** é controle: ela é garantia de Behavior. |
| `SB-PAGE-07` | Aposentada em 2026-11-23 com a página `Stories`. Experimentar um valor é papel do Playground (`SB-PAGE-06`); provar o valor, de Behavior (`SB-PAGE-08`). |
| `SB-PAGE-08` | Em Behavior, cada story **MUST** ter um `play`, testar uma garantia só, com asserções que falham quando a garantia falha, e **MUST** renderizar uma formação de Layouts. Cada valor não padrão de uma prop de aparência **MUST** ter uma story que prova o seu contrato, e cada estado estrutural **MUST** ter uma story por formação em que a sua estrutura difere. Callbacks como args `fn()`, conferidos. Nenhuma garantia de um `play` antigo se perde. |
| `SB-PAGE-09` | Em Usages, o conteúdo **MUST** ser real e cada story **MUST** nomear, com link, a formação de Layouts que preenche. Um caso que só organiza campos preenche o `Default`. Placeholder, formação sem Layout e dois casos com o mesmo registro e a mesma formação **NEVER**. |
| `SB-PAGE-10` | Em Layouts, cada story **MUST** ser uma formação que serve a mais de um caso, com conteúdo neutro de um domínio só, e o `Default` **MUST** existir e vir primeiro. O único controle permitido é o `state` (`SB-PAGE-12`). Um valor de prop de aparência (`size`, `variant`), um estado que só muda a aparência (`disabled`), ligar ou desligar uma parte, trocar o elemento, um corpo de campos de um caso só e `play` **NEVER**. |
| `SB-PAGE-11` | Toda story **MUST** seguir as regras de escrita da sua página (§ 4): o nome do export e a descrição. |
| `SB-PAGE-12` | Um estado estrutural (§ 3.3.1) **MUST** existir no componente e **MUST** ser um eixo de cada formação, montado em `<componente>-layouts.tsx` e exposto pelo controle `state` em Layouts e no Playground. Uma formação nomeada por um estado (`Loading`, `ErrorRow`) e um skeleton que só a story desenha **NEVER**. |

## 4. Regras de escrita de cada página

### 4.1 Playground

- **Export:** `Playground`, e mais nenhum.
- **Args padrão:** os do `Default`, com o conteúdo neutro do domínio do componente.
- **`argTypes.description`:** uma linha, começando pelo que o controle liga. Um prop: ``The `size` of `RecordDialog`.`` e, se preciso, o efeito. Um texto: ``Text of `AlertTitle`; empty removes the part.`` Uma parte: ``Passes `RecordDialogCreateMore` in `footerStart`.``

### 4.2 Layouts

- **Export:** a organização em PascalCase, um substantivo que diz onde as coisas ficam: `Default`, `InlineProperties`, `RowProperties`, `CollapsibleSections`, `PropertyBarOverBody`, `InPopover`.
- **Nunca** o propósito ou o domínio (`LaunchChecklist`, `Checkout`, `NoteEditor`), o nome de um componente usado (`Editor`, `WithAccordion`), um valor de prop (`Large`), um estado (`Loading`, `Disabled`, `ErrorRow`) ou uma parte ligada ou desligada (`WithoutIcon`, `TitleOnly`, `WithActions`).
- **`argTypes.description` do `state`:** uma linha, ``The structural state of the formation.``, a mesma em todas as stories, declarada no `meta`.
- **Descrição** (`parameters.docs.description.story`): duas frases no máximo. A primeira diz onde fica cada parte ("The headline, then one row per property, with the label on the start and the value on the end."). A segunda diz quando escolher ("For records whose properties need their name in view."). Sem citar casos, domínios ou Usages. O `Default` não precisa de descrição.

### 4.3 Behavior

- **Export:** a garantia como frase no presente, em PascalCase, com o sujeito quando não é o componente: `ClosesOnTrue`, `NoCancelWithoutCancelLabel`, `SmallSizeNarrowsThePopup`, `ErrorVariantSetsDataVariant`. Nunca só um estado (`Small`, `Default`) nem o nome de uma formação.
- **Descrição:** nenhuma, a não ser quando o nome não carrega a condição; então uma frase.
- **`render`:** a formação de Layouts que exercita a garantia, pelo nome (`<RowPropertiesDialog />`), com os args da garantia.

### 4.4 Usages

- **Export:** o caso real, pelo registro ou pela tarefa (`Contacts`, `NewNote`, `Events`, `SelectDuration`). Nunca o nome de uma formação.
- **Descrição:** a primeira frase diz o que o caso cria ou mostra e linka a formação ("The create step of a lead, on the [Row Properties](?path=/story/…) layout: …"). As seguintes dizem só o que o leitor não vê no canvas: os valores iniciais, o que habilita o envio, onde a mesma composição é reaproveitada.
- **Conteúdo:** na língua do produto, com os rótulos que o produto usa.

## 5. Onde vai uma story nova

| A story nova… | Vai para |
| --- | --- |
| deixa o leitor mudar textos, valores e partes | `Playground`, como mais um controle, nunca como outra story |
| é uma organização das partes e do conteúdo que serve a mais de um caso | `Layouts` |
| liga ou desliga uma parte, ou troca o elemento | controle do `Playground` e garantia de `Behavior` |
| mostra um valor de prop de aparência, ou um estado que só muda a aparência (`size`, `disabled`) | controle do `Playground` e uma story de `Behavior` que prova o valor |
| mostra um estado que troca as partes (skeleton, corpo de erro, vazio) | o controle `state` de cada formação em `Layouts` e no `Playground`, e uma story de `Behavior` por formação em que a estrutura difere |
| mostra as partes, e não um estado | `API Reference` (`Anatomy`) |
| confere algo com `play` | `Behavior`, renderizando uma formação de Layouts |
| traz texto ou dado real | `Usages`, nomeando a formação que preenche |
| só organiza campos para um caso | `Usages`, sobre o `Default` |

## 6. Conciliação com as outras famílias

| Regra | Na estrutura de páginas |
| --- | --- |
| `SB-DOC-01` (autodocs alcança o arquivo) | Vale para o catálogo que ainda usa a página gerada. Um componente nestas páginas cumpre o papel da página de docs com o MDX anexado e desliga o autodocs (`SB-PAGE-02`). |
| `SB-DOC-02` (descrição de prop só no JSDoc) | A fonte continua única. Se o projeto escreve JSDoc, a tabela da API Reference **não** repete a descrição. Se o projeto proíbe comentários em componentes (como `tc96-parttens`), a tabela da API Reference é a fonte única. |
| `SB-DOC-04` (story só de docs sai do runner) | O CSF oculto da API Reference sai da barra lateral (`'!dev'`) mas **fica no runner**, para o axe cobrir o que a página mostra. |
| `SB-CSF-08` (`argTypes` é exceção) | Os args do Playground e o `state` de Layouts não têm fonte no docgen, então declaram `argTypes`. Um `argTypes` que só repete o que o docgen inferiria continua errado. |
| `SB-CSF-04` (estado nomeado é `args`) | O Playground nomeia o estado pelos args. Layouts é onde o `render` muda de propósito, e por isso cada story de lá se nomeia pela formação, não por um estado; o estado estrutural continua sendo um arg, o `state`. |

## 7. Ordem na barra lateral

O `storySort` do `preview` fixa a ordem das seções sob o nó do componente:

```js
const sections = ['API Reference', 'Playground', 'Layouts', 'Behavior', 'Usages']
```

Enquanto houver componentes no modelo antigo, a lista mantém `Stories` entre `Playground` e `Layouts`. Configurar o `preview` é papel da skill de setup.

## 8. Trade-offs

- **MDX × autodocs.** O MDX diz tudo o que o autodocs não diz, mas é mantido à mão: nem `tsc` nem o runner o verificam.
- **Sem `Stories` × um valor por story.** Ninguém vê mais cada valor como página própria; o Playground troca os valores, e a story de Behavior de cada valor mantém o axe em todos os temas. O custo é uma revisão visual que precisa do Playground para comparar valores.
- **Formações × partes ligadas e desligadas.** Layouts fica curto e diz o que o consumidor escolhe. As variações de uma parte ficam no Playground, sem story própria; o que garante a ausência da parte é o `play` de Behavior.
- **Estado estrutural como eixo × estado como formação ou página própria.** Layouts fica com uma story por formação, e o skeleton muda junto da formação que imita. Uma página `States` traria de volta a ambiguidade de `Stories` e ainda teria de escolher uma formação por story; uma story por par formação × estado em Layouts multiplicaria a página. O custo é que o catálogo mostra um estado por vez, e só Behavior tem uma story fixa para cada par.
- **Behavior sobre Layouts × harness livre.** Um teste nunca confere algo que o catálogo não mostra. O custo é que uma garantia que nenhuma formação exercita pede um harness em volta de uma formação, não uma composição inventada.
- **Usages ligadas a Layouts × exemplos soltos.** A mesma formação não se copia em cada caso sem nome. O custo é manter os links das Usages quando uma formação muda de nome.
- **Migração.** Componentes no modelo de seis páginas convivem com estes até migrarem.

## Relacionados

- [Storybook](storybook.md) — hub
- [Storybook - Stories e Args](storybook-stories-e-args.md) — as regras de cada arquivo de story
- [Storybook - Docs e Autodocs](storybook-docs-e-autodocs.md) — a página gerada, que estas páginas substituem
- [Storybook - Testes e Interações](storybook-testes-e-interacoes.md) — o `play` das stories de Behavior

## Fontes consultadas

Verificadas diretamente em **2026-11-20**:

- [MDX](https://storybook.js.org/docs/writing-docs/mdx)
- [Autodocs](https://storybook.js.org/docs/writing-docs/autodocs)
- [Tags](https://storybook.js.org/docs/writing-stories/tags)
- [Naming components and hierarchy](https://storybook.js.org/docs/writing-stories/naming-components-and-hierarchy)
- [Doc blocks: Controls](https://storybook.js.org/docs/api/doc-blocks/doc-block-controls), [ArgTypes](https://storybook.js.org/docs/api/doc-blocks/doc-block-argtypes), [Canvas](https://storybook.js.org/docs/api/doc-blocks/doc-block-canvas), [Description](https://storybook.js.org/docs/api/doc-blocks/doc-block-description)
- [Interaction testing](https://storybook.js.org/docs/writing-tests/interaction-testing)

**Notas de verificação:**

- **`'!dev'` tira a story da barra lateral e a mantém nos docs.** A tag `test`, aplicada por padrão, a mantém no runner. Confirmado no índice (`index.json`) do Storybook 10.5.
- **`<Canvas of={X.Story} meta={X} />` renderiza uma story de um CSF não anexado.** Está na doc do Canvas.
- **Um doc anexado com `name` igual ao último segmento do título aparece como item único**, sem `Docs` aninhado. Verificado no navegador.
- **MDX e autodocs no mesmo componente:** a doc recomenda remover o `autodocs` para evitar erros, mas não diz qual dos dois vence.
- **Um atributo `code={…}` em MDX perde a indentação inicial das linhas.** Use blocos de código cercados ou uma string importada com `?raw`.
- **O modelo de 2026-11-23 é decisão de projeto, não da documentação do Storybook**, que não prescreve páginas por componente.

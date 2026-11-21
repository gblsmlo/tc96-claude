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

> Satélite de [Storybook](storybook.md). Cobre **como um componente de design system é documentado de ponta a ponta**: em quais páginas, em que ordem, o que cada uma pode conter e o que a separa das outras. As regras de cada arquivo de story continuam em [Storybook - Stories e Args](storybook-stories-e-args.md); as da página gerada, em [Storybook - Docs e Autodocs](storybook-docs-e-autodocs.md).
>
> **Vale nos dois caminhos de framework.** Os exemplos escrevem `@storybook/react-vite`; sob [Storybook - TanStack React](storybook-tanstack-react.md), troque o import.
>
> Referência viva: `UI/Alert` em `tc96-parttens` (`apps/storybook/src/ui/alert/`), com o guia `Get Started/Component Docs` (`apps/storybook/src/get-started/component-docs.mdx`).

---

## 1. O problema que a estrutura resolve

A página gerada pelo autodocs junta numa coisa só o contrato, a demonstração, os estados e os testes. Três sintomas aparecem cedo:

- **A página não diz o que importa.** O autodocs mostra só as props da raiz como o TypeScript as vê. Nada sobre as outras partes, os atributos `data-*` nem como as partes se combinam.
- **Teste escondido em demo.** Uma story de apresentação com `play` reexecuta asserções a cada abertura e mistura aparência com garantia.
- **Stories que se sobrepõem.** "Variante", "composição" e "exemplo" sem critério viram três páginas que mostram a mesma coisa.

A resposta é **uma página por pergunta**. Cada página responde uma só, e cada story nova tem um lugar só (§ 4).

## 2. As seis páginas

| Ordem | Página | Pergunta | Arquivo | Muda entre as stories |
| --- | --- | --- | --- | --- |
| 1 | `API Reference` | O que posso importar, passar e estilizar? | `api-reference.mdx` + `api-reference.stories.tsx` | — (MDX) |
| 2 | `Playground` | O que acontece se eu mudar isto? | `playground.stories.tsx` | — (uma story) |
| 3 | `Stories` | Como fica cada valor de prop? | `stories.stories.tsx` | só `args` |
| 4 | `Behavior` | O que ele garante? | `behavior.stories.tsx` | a garantia testada |
| 5 | `Usages` | Como lê com conteúdo real? | `usages.stories.tsx` | o caso de uso |
| 6 | `Layouts` | Como as partes se combinam? (opcional) | `layouts.stories.tsx` | só a estrutura |

Os arquivos ficam numa pasta que espelha o título (`apps/storybook/src/ui/alert/`). Os títulos são `<Camada>/<Componente>/<Página>`. A ordem fica no `storySort` do `preview` (§ 6).

Arquivos de apoio, na mesma pasta, quando há o que guardar:

| Arquivo | Guarda | Usado por |
| --- | --- | --- |
| `<componente>-controls.ts` | args, valores padrão e `argTypes` do Playground | `Playground`, `Stories` |
| `<componente>-layouts.tsx` | o `Composed<Componente>` e toda composição que mais de uma página renderiza (uma de Usages que um `play` de Behavior também testa) | `Layouts`, `Behavior`, `Usages`, `Stories`, `Playground` |
| `<componente>-variants.ts` | as listas de valores (`alertVariantNames`) | todos |
| `<componente>-frame.tsx` | o decorator de largura | todos |

### 2.1 Regras — `SB-PAGE-01` a `SB-PAGE-03`

| ID | Regra |
| --- | --- |
| `SB-PAGE-01` | Um componente de design system **MUST** ser documentado nas páginas da § 2, sob o próprio nó, na ordem da tabela; `Layouts` só existe quando as partes se combinam de mais de um jeito. |
| `SB-PAGE-02` | Todo arquivo de story do componente **MUST** ter `'!autodocs'`: o MDX substitui a página gerada, e o Storybook desaconselha os dois para o mesmo componente. |
| `SB-PAGE-03` | Cada página **MUST** responder só à sua pergunta. Uma story que caberia em duas está no lugar errado ou deve virar duas (§ 4). |

## 3. O que cada página contém

### 3.1 API Reference

Um MDX **anexado** (`<Meta of={ApiReferenceStories} name="API Reference" />`) a um CSF oculto titulado `<Camada>/<Componente>/API Reference`, com `tags: ['!autodocs', '!dev']`.

- **Por que anexado:** a documentação do Storybook só mostra os doc blocks com um `Meta` anexado. Um MDX solto (`<Meta title>`) também fica em qualquer lugar da barra lateral, mas sem esse caminho documentado.
- **Por que o `name` igual ao nó:** a barra lateral mostra um item só, `API Reference`, sem um `Docs` aninhado. Verificado no navegador em 2026-11-20.
- **Por que `!dev`:** as stories do CSF oculto (a `Anatomy`) saem da barra lateral, mas continuam renderizáveis pelo `<Canvas>` do MDX e continuam no runner, então o axe cobre o que a página mostra.

Conteúdo, nesta ordem:
1. Título.
2. Uma ou duas frases do que é e quando usar.
3. Links para as outras páginas.
4. `Import`.
5. `Anatomy`: o `<Canvas>` da story oculta mais o código.
6. Uma seção por parte: a frase de abertura, a tabela de props, a linha "Also takes every prop of …", a tabela de atributos e fatos que as tabelas não mostram.
7. `Accessibility and theme`.

O que **não** entra na API Reference:
- **O Playground.** Ela só o linka, para que experimentar e ler o contrato fiquem em páginas separadas.
- **Exemplos.** Eles vão para `Usages` e `Layouts`.
- **Comparações com a origem.** Nada de COSS, shadcn ou "este workspace mudou": a página descreve o componente como ele é. A comparação, com motivo e data, vai para a documentação interna do componente.

O modelo e as regras de escrita estão em `skills/storybook-write/assets/api-reference.template.mdx` e na skill.

### 3.2 Playground

Uma story só, exportada como `Playground` num arquivo titulado `<Camada>/<Componente>/Playground`. O nome igual ao nó faz a barra lateral mostrar um item.

**Os args não são as props do componente, e sim o que o leitor quer mudar:**
- **Os textos.** Um texto vazio remove a parte.
- **As props que mudam a aparência.**
- **Um booleano por parte opcional.**

No Alert: `title`, `description`, `variant`, `icon`, `action`.

Esses args não vêm de nenhum tipo que o docgen leia. Por isso cada um ganha uma entrada em `argTypes`, com `control` e uma `description` de uma linha. Essa é a exceção prevista a `SB-CSF-08` e `SB-DOC-02` (§ 5). Não há `play`.

### 3.3 Stories

Uma story por valor não padrão de cada prop que muda a aparência, nomeada pelo estado (`Default`, `Error`, `Info`). Props de estado booleanas que mudam a aparência (`loading`, `disabled`) contam como props de aparência: uma story para o valor `true`. Trocar o elemento renderizado (`render` com um `a`, um `button`) não é prop de aparência, é estrutura: vai para Layouts.

- O `meta` usa os args, os `argTypes` e o `render` do Playground, com a composição base como padrão. A base é a que a maioria dos usos reais tem.
- Cada story só define a prop que lhe dá nome.
- **Toda prop que dá nome a alguma story sai dos controles**, no `meta` (`parameters: { controls: { exclude: ['variant', 'size', 'loading'] } }`). Trocar `Error` para `success`, ou ligar `loading` em `Secondary`, deixaria uma story que não é o que o nome diz; combinar valores é papel do Playground.
- Quando um valor exige outra estrutura (um tamanho só de ícone não comporta texto), o `Composed<Componente>` pode adaptar a estrutura a esse valor e mais nada: o texto vira `aria-label`, e a descrição do controle afetado diz que ele não age nesses valores. É a única exceção a "só muda o arg".
- O nome do export é o valor em PascalCase, prefixado pela prop quando o valor sozinho é ambíguo (`SizeIconXs`), e `name` mostra o valor como o consumidor escreve (`'Size icon-xs'`). `Error` não pode ser export (sombra o global): `ErrorVariant` com `name: 'Error'`.
- Textos e partes opcionais continuam como controles.
- Não há galeria de todos os valores lado a lado, nem `play`.

### 3.4 Behavior

- Uma story por garantia, nomeada por ela (`AnnouncedOnInsert`, `DecorativeIcon`, `Actions`), cada uma com `play` de `storybook/test`. Várias asserções sobre a mesma garantia cabem numa story; duas garantias, não. Callbacks compartilhados podem ficar como args `fn()` no `meta`; um `fn()` que a story conecta no próprio `render` para provar algo é conferido pelo `play` dela.
- Os callbacks são args `fn()`, para o painel de Interactions mostrar as chamadas.
- A story renderiza uma composição de `<componente>-layouts.tsx` quando existe uma, para o teste conferir exatamente o que o catálogo mostra.
- O `play` que testa o próprio `Anatomy` (os placeholders das partes) fica no CSF oculto da API Reference, que continua no runner; é a única garantia que não mora em Behavior.

### 3.5 Usages

- Mensagens e dados reais no contexto, nunca "Lorem" nem "Heads up!".
- Um `play` leve que confere que o conteúdo está lá basta.
- Uma story que muda props **e** estrutura ao mesmo tempo é caso de Usages.

### 3.6 Layouts

- Opcional.
- Cada story muda a estrutura da composição base e se nomeia pelo que acrescenta, tira ou troca (`TitleOnly`, `WithoutIcon`, `WithAction`, `Paragraphs`, `AsLink`). Trocar o elemento com `render` é estrutura e mora aqui.
- Existe quando há pelo menos uma estrutura além da base. Num componente que não tem partes a combinar (um calendário), a estrutura é o que fica em volta dele: dentro de um popover, ao lado de um painel de presets. Essas composições são layouts, e as props que a estrutura exige para fazer sentido (`mode="range"` num seletor de intervalo) vêm junto; o que as separa de Usages é o conteúdo, que continua neutro.
- A composição passa pelo `Composed<Componente>` com outros args sempre que ele a expressa, para não se descolar da base; um componente de layout à parte só quando o `Composed` não expressa a estrutura.
- A base nunca se repete aqui.
- As props ficam no padrão e não são controles: uma estrutura em outra variante é caso de Usages.

### 3.7 Regras — `SB-PAGE-04` a `SB-PAGE-10`

| ID | Regra |
| --- | --- |
| `SB-PAGE-04` | A API Reference **MUST** ser um MDX anexado a um CSF `<Camada>/<Componente>/API Reference` com `'!autodocs'` e `'!dev'`, com `name="API Reference"`. A `Anatomy` **MUST** morar nesse CSF. |
| `SB-PAGE-05` | A API Reference **MUST** descrever o componente como ele é: tabela de props com `Prop`, `Type`, `Default` e `Description`, a linha "Also takes", e a tabela de atributos `data-*`. Comparação com a origem e Playground embutido **NEVER**. |
| `SB-PAGE-06` | O Playground **MUST** ser uma story só, com o nome do nó. Seus controles são textos, props de aparência e de estado, um booleano por parte opcional e, quando o componente aceita `render`, a troca de elemento, cada um com `argTypes.description`. Prop de comportamento sem efeito visível (`submitOnEnter`, `closeOnSelect`, `validationMode`) **NEVER** é controle: ela é garantia de Behavior. |
| `SB-PAGE-07` | Em Stories, cada story **MUST** diferir das outras só pelo arg que lhe dá nome, sobre a composição base, **MUST** parecer diferente de `Default` no viewport padrão, e toda prop que nomeia alguma story **MUST** sair dos controles. Props de estado que mudam a aparência entram; troca de elemento não. `play` e galeria **NEVER**. |
| `SB-PAGE-08` | Em Behavior, cada story **MUST** ter um `play` e testar uma garantia só, com asserções que falham quando a garantia falha (uma sombra que o componente sempre tem não prova foco; `:focus-visible` prova). Callbacks como args `fn()`; o que a story conecta para provar algo é conferido pelo `play` dela. Nenhuma garantia de um `play` antigo se perde; a do `Anatomy` fica no CSF oculto. |
| `SB-PAGE-09` | Em Usages, o conteúdo **MUST** ser real. Placeholder **NEVER**. |
| `SB-PAGE-10` | Em Layouts, cada story **MUST** diferir só pela estrutura (inclusive a troca de elemento por `render` e o que envolve o componente, como um popover), nomeada pelo que acrescenta, tira ou troca, e passar pelo `Composed<Componente>` quando ele a expressa. Só as props que a estrutura exige entram. Repetir a base ou expor props como controles **NEVER**. |

## 4. Onde vai uma story nova

| A story nova… | Vai para |
| --- | --- |
| é o `render` base com outro valor de uma prop de aparência, ou de estado (`loading`, `disabled`) | `Stories` |
| precisa de outro `render`: uma parte acrescentada, removida, repetida ou movida, ou outro elemento (`render={<a />}`) | `Layouts` |
| mostra as partes, e não um estado | `API Reference` (`Anatomy`) |
| deixa o leitor mudar textos, props e partes de uma vez | `Playground`, como mais um controle, nunca como outra story |
| traz texto ou dado real, qualquer que seja a estrutura | `Usages` |
| confere algo com `play` | `Behavior`, renderizando uma composição de Layouts quando existir |

Uma story que muda prop e estrutura ao mesmo tempo é caso de Usages, ou vira duas: uma em cada página.

## 5. Conciliação com as outras famílias

| Regra | Na estrutura de páginas |
| --- | --- |
| `SB-DOC-01` (autodocs alcança o arquivo) | Vale para o catálogo que ainda usa a página gerada. Um componente nas páginas da § 2 cumpre o papel da página de docs com o MDX anexado e desliga o autodocs (`SB-PAGE-02`). O autodocs continua herdado do `preview` para os demais. |
| `SB-DOC-02` (descrição de prop só no JSDoc) | A fonte continua única. Se o projeto escreve JSDoc, a tabela da API Reference **não** repete a descrição. Se o projeto proíbe comentários em componentes (como `tc96-parttens`), a tabela da API Reference é a fonte única. Duas fontes **NEVER**. |
| `SB-DOC-04` (story só de docs sai do runner) | O CSF oculto da API Reference sai da barra lateral (`'!dev'`) mas **fica no runner**, para o axe cobrir o que a página mostra. É uma exceção deliberada. |
| `SB-CSF-08` (`argTypes` é exceção) | Os args do Playground e de Stories não têm fonte no docgen, então declaram `argTypes`. Isso é a exceção, não a regra: um `argTypes` que só repete o que o docgen inferiria continua errado. |
| `SB-CSF-04` (estado nomeado é `args`) | Stories é a aplicação direta. Layouts é onde o `render` muda de propósito, e por isso cada story de lá é nomeada pela estrutura, não por um estado. |

## 6. Ordem na barra lateral

O `storySort` do `preview` fixa a ordem das seções sob o nó do componente:

```js
const sections = ['API Reference', 'Playground', 'Stories', 'Behavior', 'Usages', 'Layouts']
```

No `tc96-parttens`, a lista entra na função que já ordena as raízes. Configurar o `preview` é papel da skill de setup. Esta nota só exige que a ordem exista.

## 7. Trade-offs

- **MDX × autodocs.** O MDX diz tudo o que o autodocs não diz, mas é mantido à mão: nem `tsc` nem o runner o verificam. Uma prop renomeada ou um id de story num link envelhece calado.
- **Anexado × solto.** O MDX anexado segue o caminho documentado. O custo é um CSF oculto a mais.
- **Tabela à mão × `<ArgTypes>`.** O `<ArgTypes>` lê descrições de JSDoc e, sem JSDoc, mostra só tipos. A tabela à mão pode divergir do tipo.
- **Behavior separado × `play` em toda story.** A apresentação fica limpa. O custo é renderizar a mesma composição duas vezes, e o arquivo de composições mantém uma fonte só.
- **Estado fixo × controles livres.** A story sempre mostra o estado que o nome promete. Desligar uma parte em Stories chega a uma estrutura que Layouts também nomeia: os controles exploram um estado, e Layouts mantém as estruturas nomeadas e testadas.
- **Estados nomeados × galerias.** Cada valor ganha link e controles próprios, mas uma revisão visual não vê mais todos os valores lado a lado. Para isso serve o Playground.
- **Migração.** Componentes antigos convivem com a página gerada até migrarem.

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
- **`<Controls of>` de um CSF não anexado não está na doc**, mas funcionou no navegador em 2026-11-20. A estrutura não depende disso, porque a API Reference não embute controles.
- **Um doc anexado com `name` igual ao último segmento do título aparece como item único**, sem `Docs` aninhado. Verificado no navegador; a doc só descreve esse recolhimento para uma story única.
- **MDX e autodocs no mesmo componente:** a doc recomenda remover o `autodocs` para evitar erros, mas não diz qual dos dois vence.
- **Um atributo `code={…}` em MDX perde a indentação inicial das linhas.** Use blocos de código cercados ou uma string importada com `?raw`.

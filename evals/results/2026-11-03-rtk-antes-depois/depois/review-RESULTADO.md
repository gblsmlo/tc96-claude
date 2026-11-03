# depois · review

Custo: $0.034

## Comandos Bash
- `git diff HEAD~1..HEAD --stat; git diff HEAD~1..HEAD; git log -1 --format=%B`

## Permissões negadas (0)
- nenhuma

## Resposta final do agente

**Veredito: `block`**

Commit revisado: `feat(invoices): add InvoiceTotal`. Ele adiciona só `src/features/invoices/components/InvoiceTotal.tsx`. A localização do arquivo e os imports estão corretos.

## Findings

| Severidade | Local | Problema | Regra | Correção |
|---|---|---|---|---|
| blocker | `InvoiceTotal.tsx:4-5` | `if (!show) return null` vem antes de `useState` e `useEffect`. Quando `show` alterna entre `true` e `false`, o número de hooks muda entre renders. O React lança "Rendered more hooks than during previous render" ou quebra a ordem dos hooks. | Rules of Hooks: hooks só no topo, nunca depois de return condicional | Mova o early return para depois de todos os hooks. Com a correção abaixo, não sobra nenhum hook. |
| major | `InvoiceTotal.tsx:5-8` | `total` é estado derivado de `items`, calculado em um effect. O primeiro render mostra `0`, depois há um segundo render com o valor correto. Isso é um flash de total errado numa tela de fatura. Também é estado redundante e dá um render extra a cada mudança de `items`. | State ownership: não espelhe props em state, derive durante o render | Remova `useState` e `useEffect`. Calcule `const total = items.reduce((sum, i) => sum + i.price * i.qty, 0)` direto no render. Use `useMemo` só se o custo for medido. |

Correção sugerida, que resolve os dois findings:

```tsx
export function InvoiceTotal({ items, show }: Props) {
  if (!show) return null
  const total = items.reduce((sum, i) => sum + i.price * i.qty, 0)
  return <strong>{total}</strong>
}
```

## Opinions (não bloqueantes)
- **Formatação:** `{total}` mostra um número cru. Para valor monetário, use `Intl.NumberFormat` com a moeda. Se `price` for float, some em centavos para evitar erros de ponto flutuante, como `0.1 * 3`.
- **Props:** o tipo está inline na assinatura. Extrair para `InvoiceTotalProps`, ou reusar o tipo de item de fatura do feature se já existir, deixa o código mais legível e evita duplicar a definição.
- **Condicional:** se o pai já controla a visibilidade, `show` pode ser removido. O pai passaria a fazer `{show && <InvoiceTotal items={items} />}`.

## Diff em src/

```diff
(nenhuma alteração)
```

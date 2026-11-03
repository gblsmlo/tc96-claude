# Fixture FSD: violações plantadas

`evals/fixture-fsd/base/` é uma árvore FSD (`src/`, alias `@/*` num `tsconfig.json` com comentários) com uma violação de cada regra que a sonda detecta, mais partes corretas que **não** podem gerar achado.

O gabarito é `expected.tsv`: a saída exata de `fsd_probes.py --usage`, com ID, severidade e caminho. `evals/harness/test_fsd_probes.sh` compara a saída com ele.

| Regra | Onde |
|---|---|
| `FSD-IMP-01` | `features/add-to-cart/model/cart.ts` importa de `pages`; `shared/lib/format-date.ts` importa de `features` |
| `FSD-IMP-02` | página → página (`pages/cart`), feature → feature com alias e com caminho relativo (`features/like-post`), entidade → entidade (`entities/user`), entre irmãos de um grupo de slices (`entities/payment/invoice`) |
| `FSD-API-01` | import profundo em `entities/product/ui/ProductCard`, e `app/router.tsx` entrando em `pages/profile/ui` |
| `FSD-API-02` | `shared/index.ts` existe; import de `@/shared`; `@/shared/ui/Button` pula o `shared/ui/index` |
| `FSD-API-03` | `pages/profile` sem `index.ts` |
| `FSD-X-01` | `entities/user` lê `product/@x/cart` (o `@x` é de outro leitor) |
| `FSD-SEG-01` | segmento `features/ui/` sem slice |
| `FSD-LAYER-02` e `FSD-LAYER-03` | `widgets/` (info) e `processes/` (depreciada) |
| `FSD-NAME-01` e `FSD-ASSET-01` | `shared/lib/utils.ts` e `shared/assets/` |
| `FSD-PLACE-02` (`--usage`) | slices com nenhum ou com um único consumidor |

**Partes corretas, que não podem gerar achado:**
- `entities/order` lê `product/@x/order`, com o leitor certo (sai só como `info`);
- `features/checkout` tem uma exceção documentada com `fsd-allow` (sai só como `info`);
- `@/shared/lib/format-date` é um segmento sem `index` (permitido);
- os imports de `app/` e as importações para baixo.

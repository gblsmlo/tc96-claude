---
description: "The vocabulary.ts template of a feature: every word of its screens, and the section it joins."
---

# Template: vocabulary

Placeholders and shapes are in [templates.md](templates.md).

## `vocabulary.ts` of the feature, and the section (L, D, A, G)

Every word of the capability's screens lives in the feature, at its root beside `index.ts`:

```ts
// features/invoices/vocabulary.ts
/** The words of the invoices screens, in pt-BR. */
export const invoicesVocabulary = {
  title: 'Faturas',
  description: 'As faturas da sua organização.',
  total: (count: number) => (count === 1 ? '1 fatura' : `${count} faturas`),
  previous: 'Anterior',
  next: 'Próxima',
  back: 'Voltar para as faturas',
  create: { label: 'Nova fatura', hint: '…', submit: 'Criar fatura', done: 'Fatura criada.', refused: '…', failed: '…' },
  empty: { title: 'Nenhuma fatura ainda', description: 'Crie a primeira fatura da sua organização.' },
  invoice: {
    label: 'Detalhe da fatura',
    entity: { article: 'a', list: { label: 'Voltar para as faturas', to: '/invoices' }, singular: 'fatura' },
  },
  listError: { title: 'Não foi possível listar as faturas', description: 'Confira os filtros.' },
  forbidden: { statement: 'Você não tem permissão para ver as faturas desta organização.', subject: 'ver as faturas' },
} as const
```

The app's `src/config/vocabulary.ts` keeps only the words the shell and features share (`shell`, `navigation`); the words of a refusal or a failure are `features/error`'s `errorVocabulary`, and the capability names only its own act (`forbidden`, `listError`); the capability adds its section's label there, since the shell draws it:

```ts
// config/vocabulary.ts, inside `vocabulary.navigation`
    invoices: 'Faturas',
```

```ts
// features/shell/navigation.tsx (or config/navigation.ts), in the sections of the sidebar
  { to: '/invoices', title: vocabulary.navigation.invoices },
```

The shell owns the app's frame and its navigation; the capability adds one entry and nothing else there.

The feature's vocabulary is private: it is not exported from `index.ts`, and a test imports it by path.

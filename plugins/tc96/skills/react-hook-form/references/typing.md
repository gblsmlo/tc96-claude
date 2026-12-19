---
description: The three useForm generics, FieldPath, Control and typed context.
docs:
  - https://react-hook-form.com/ts
  - https://github.com/react-hook-form/resolvers#typescript
---

# Typing a form

Scope: the TypeScript side of react-hook-form 7.x with `zodResolver`,
compiled with `tsc --strict` on react-hook-form 7.93.0, @hookform/resolvers
7.0.22 and zod 4.6.7. What `z.input` and `z.output` hold for each Zod piece
is `../../zod/references/rules/parse-infer-types.md`; this file says which
generic of the form takes which.

## The three generics

`useForm<TFieldValues, TContext, TTransformedValues>`:

| Generic | Holds | From a Zod schema |
| --- | --- | --- |
| `TFieldValues` | the values the fields hold: `defaultValues`, `register` names, `watch`, `errors` | `z.input<typeof schema>` |
| `TContext` | the type of the `context` option | `unknown` when unused |
| `TTransformedValues` | what `handleSubmit` passes to `onValid` | `z.output<typeof schema>` |

`zodResolver(schema)` returns `Resolver<z.input<S>, Context, z.output<S>>`,
so with no generic on `useForm` all three are inferred. Name them only when
the form type must be written down, and then name all three
(`rules/val-three-generics.md`).

```tsx
const orderSchema = z.object({
  quantity: z.string().transform(Number),
  express: z.boolean().default(false),
});

export function OrderForm({ onSave }: { onSave: (order: z.output<typeof orderSchema>) => void }) {
  const { register, handleSubmit } = useForm({
    resolver: zodResolver(orderSchema),
    defaultValues: { quantity: "1", express: false },
  });
  // onValid receives { quantity: number; express: boolean }
  return <form onSubmit={handleSubmit(onSave)}><input {...register("quantity")} /></form>;
}
```

With `zodResolver(schema, undefined, { raw: true })` the output generic is
`z.input` too, matching the raw values it passes on.

## Names and control

| Need | Type |
| --- | --- |
| a field name prop that autocompletes and fails on a typo | `FieldPath<T>` (`rules/ctrl-fieldpath-name.md`) |
| a name that must point at an array field | `FieldArrayPath<T>` |
| the value type at a name | `FieldPathValue<T, N>` |
| the `control` prop of a reusable field | `Control<T>`; with a transforming schema `Control<T, unknown, TOut>` |
| the submit handler | `SubmitHandler<TOut>`; the invalid handler `SubmitErrorHandler<T>` |
| the errors object | `FieldErrors<T>` |
| a section under `FormProvider` | `useFormContext<T>()` (`rules/ctx-generic-usecontext.md`) |

`useFormContext()` with no generic is `UseFormReturn<FieldValues>`, where a
name is any string: the compiler stops checking names in that component.

```tsx
type Profile = { name: string; address: { city: string } };

function CityField<T extends FieldValues>({ control, name }: { control: Control<T>; name: FieldPath<T> }) {
  const { field } = useController({ control, name });
  return <input {...field} value={field.value ?? ""} />;
}

function AddressSection() {
  const { control } = useFormContext<Profile>();
  return <CityField control={control} name="address.city" />;
}
```

## What a JavaScript file loses

`rules/val-three-generics.md`, `rules/val-derive-form-type.md` and
`rules/ctrl-fieldpath-name.md` are type rules; in a `.js` or `.jsx` file
they do not apply, and the form relies on the tests of `testing-forms.md`.

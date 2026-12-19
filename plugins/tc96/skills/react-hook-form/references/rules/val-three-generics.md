---
id: RHF-VAL-02
title: Name all three useForm generics, or none, when the schema transforms
since: "7.0"
docs:
  - https://react-hook-form.com/ts
  - https://github.com/react-hook-form/resolvers#zod
---

# Name all three useForm generics, or none, when the schema transforms

A schema with `.transform()`, `.default()`, `z.coerce` or a pipe has an input
type and a different output type (`../../../zod/references/rules/parse-infer-types.md`).
The fields hold the input; `handleSubmit` receives the output.
`useForm<z.infer<typeof schema>>` pins both to the output, which clashes with
`zodResolver` and types the fields wrong.

## Bad

```tsx
const settingsSchema = z.object({
  pageSize: z.string().transform(Number),
  debug: z.boolean().default(false),
});

function SettingsForm() {
  // @ts-expect-error the resolver's input type is not the schema's output type
  const form = useForm<z.infer<typeof settingsSchema>>({ resolver: zodResolver(settingsSchema) });
  return <input {...form.register("pageSize")} />;
}
```

## Good

```tsx
const settingsSchema = z.object({
  pageSize: z.string().transform(Number),
  debug: z.boolean().default(false),
});
type SettingsInput = z.input<typeof settingsSchema>;
type Settings = z.output<typeof settingsSchema>;

function SettingsForm({ onSave }: { onSave: (settings: Settings) => void }) {
  const { register, handleSubmit } = useForm<SettingsInput, unknown, Settings>({
    resolver: zodResolver(settingsSchema),
    defaultValues: { pageSize: "20", debug: false },
  });
  return <form onSubmit={handleSubmit(onSave)}><input {...register("pageSize")} /></form>;
}
```

Leaving all three out lets `zodResolver` infer them (`../typing.md § The three generics`).

## Notes

- A schema with no transform, default or coerce has equal input and output;
  one generic compiles, and naming the input still reads clearer.
- In a JavaScript file this rule does not apply.

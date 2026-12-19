---
id: RHF-ARRAY-02
title: Make every field array entry an object, never a primitive
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usefieldarray
---

# Make every field array entry an object, never a primitive

The docs state `useFieldArray` does not support flat arrays: each entry must
be an object, because the hook attaches its `id` to the entry and registers
fields by name under it. `tags: string[]` has no name to register.

## Bad

```tsx
type Post = { tags: string[] };
declare const control: Control<Post>;

// @ts-expect-error "tags" is not an array of objects, so it is not a FieldArrayPath
useFieldArray({ control, name: "tags" });
```

## Good

```tsx
const postSchema = z.object({ tags: z.array(z.object({ value: z.string().min(1) })) });
type Post = z.input<typeof postSchema>;

function Tags({ control, register }: { control: Control<Post>; register: UseFormReturn<Post>["register"] }) {
  const { fields, append } = useFieldArray({ control, name: "tags" });
  return (
    <>
      {fields.map((field, index) => <input key={field.id} {...register(`tags.${index}.value`)} />)}
      <button type="button" onClick={() => append({ value: "" })}>Add tag</button>
    </>
  );
}
```

## Notes

- When the API wants `string[]`, map once after `handleSubmit`
  (`tags.map((t) => t.value)`), or with a transform in the schema and the
  three generics (`val-three-generics.md`).

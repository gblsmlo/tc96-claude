---
id: ZOD-SCHEMA-04
title: Define recursive schemas with getters
since: "4.0"
docs:
  - https://zod.dev/api#recursive-objects
  - https://zod.dev/api#circularity-errors
---

# Define recursive schemas with getters

Zod 4 lets an object refer to itself (or to another schema declared later) through a getter on the
key: `get children() { return z.array(categorySchema); }`. The getter is evaluated lazily, so the
reference works at runtime, and `z.infer` produces the recursive type without a hand-written
interface. Declaring the type by hand and casting the schema to `z.ZodType<T>` is no longer
needed for object trees, and it loses the concrete schema type (no `.shape`, no `.extend`).

## Bad

```ts
interface Category { name: string; children: Category[] }

const categorySchema: z.ZodType<Category> = z.object({
  name: z.string(),
  children: z.lazy(() => z.array(categorySchema)),
});

// @ts-expect-error the annotation hides the object schema, so .shape is gone
categorySchema.shape;
```

The type is written twice and the schema is widened to `ZodType`, losing object methods.

## Good

```ts
const categorySchema = z.object({
  name: z.string(),
  get children() { return z.array(categorySchema); },
});
type Category = z.infer<typeof categorySchema>; // { name: string; children: Category[] }

const userSchema = z.object({ email: z.email(), get posts() { return z.array(postSchema); } });
const postSchema = z.object({ title: z.string(), get author() { return userSchema; } });

const withSlug = categorySchema.extend({ slug: z.string() }); // still a ZodObject
```

The getter defers the lookup, inference stays exact, and mutual recursion works the same way.

## Notes

- If the getter's expression uses the schema inside a callback or value (`.default([])`,
  `.refine(...)`, `.transform(...)`), TypeScript can report TS7023 ("implicitly has return type
  'any'"). Add an explicit return type to the getter:

  ```ts
  const folderSchema = z.object({
    name: z.string(),
    get subfolders(): z.ZodDefault<z.ZodArray<typeof folderSchema>> {
      return z.array(folderSchema).default([]);
    },
  });
  ```

- Plain `.optional()`, `.nullable()`, `z.union([...])` and `.max(n)` inside the getter compiled
  without annotations in 4.6.7.
- `z.lazy()` still exists. The docs now show it only in the illustrative definition of `z.json()`,
  a recursive union with no object to put a getter on. Use it only for that case, and annotate the type yourself.
- Recursive schemas validate recursive data; they do not detect cycles in the input object.

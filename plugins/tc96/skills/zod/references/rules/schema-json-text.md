---
id: ZOD-SCHEMA-07
title: Decode JSON text before validating it; z.json() does not parse strings
since: "4.1"
docs:
  - https://zod.dev/codecs#jsonschema
  - https://zod.dev/codecs
---

# Decode JSON text before validating it; z.json() does not parse strings

`z.json()` checks that a value is JSON-compatible: strings, numbers, booleans, `null`, arrays and
plain objects of those. It does not call `JSON.parse`. Given the text `'{"a":1}'` it succeeds and
returns the same string, because a string is valid JSON data. Values like `Date`, `undefined` or
functions fail. To accept JSON text (a header, a `localStorage` value, a DB text column), decode
the string first, then validate the result with a real schema.

## Bad

```ts
const preferencesSchema = z.json();

declare const stored: string; // '{"theme":"dark","pageSize":20}'
const prefs = preferencesSchema.parse(stored);
// prefs is the string itself, not an object; no field was checked
```

The parse succeeds on any string, so the "validated" value is still unparsed text.

## Good

```ts
const jsonText = <T extends z.ZodType>(schema: T) =>
  z.codec(z.string(), schema, {
    decode: (text, ctx) => {
      try {
        return JSON.parse(text);
      } catch (err) {
        ctx.issues.push({ code: "invalid_format", format: "json", input: text, message: (err as Error).message });
        return z.NEVER;
      }
    },
    encode: (value) => JSON.stringify(value),
  });

const preferencesSchema = jsonText(z.object({ theme: z.enum(["light", "dark"]), pageSize: z.number().int() }));

declare const stored: string;
const result = preferencesSchema.safeParse(stored); // object on success; JSON or field issues on failure
const text = preferencesSchema.encode({ theme: "light", pageSize: 10 }); // back to a JSON string
```

The codec parses the text, reports bad JSON as an `invalid_format` issue, then validates the object.

## Notes

- This helper follows the pattern of the codecs docs page. The docs say such helpers
  are not built into Zod; copy one into your project.
- Codecs need zod 4.1 or later. Without them, use a transform and a pipe; this cannot be encoded back:

  ```ts
  const preferencesTextSchema = z
    .string()
    .transform((text, ctx) => {
      try { return JSON.parse(text) as unknown; } catch {
        ctx.addIssue({ code: "custom", message: "Invalid JSON" });
        return z.NEVER;
      }
    })
    .pipe(z.object({ theme: z.enum(["light", "dark"]), pageSize: z.number().int() }));
  ```

- Use `z.json()` itself for fields that hold arbitrary JSON you store as is (for example a
  webhook's `metadata`), or as the output schema of the codec when any JSON value is allowed.
- `.parse` and `.decode` behave the same at runtime; `.decode` types its input as `string`.

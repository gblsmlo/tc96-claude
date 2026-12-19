---
id: RHF-CORE-04
title: Register a field once, with register or with Controller, never both
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
---

# Register a field once, with register or with Controller, never both

`Controller` and `useController` register their field. Calling `register`
on the same name too makes two registrations fight over one value: the DOM
ref of one and the controlled value of the other diverge, and the submitted
value depends on which wrote last.

## Bad

```tsx
declare function Select(props: { value: string; onChange: (v: string) => void; name?: string }): ReactNode;

function CountryForm() {
  const { register, control } = useForm({ defaultValues: { country: "BR" } });
  return (
    <Controller
      control={control}
      name="country"
      render={({ field }) => (
        <Select {...register("country")} value={field.value} onChange={field.onChange} />
      )}
    />
  );
}
```

## Good

```tsx
declare function Select(props: { value: string; onChange: (v: string) => void; name?: string }): ReactNode;

function CountryForm() {
  const { control } = useForm({ defaultValues: { country: "BR" } });
  return (
    <Controller
      control={control}
      name="country"
      render={({ field }) => <Select name={field.name} value={field.value} onChange={field.onChange} />}
    />
  );
}
```

## Notes

- A probe for review: a file with both `<Controller`/`useController(` and
  `register(` for the same name.

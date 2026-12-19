---
id: RHF-CTRL-04
title: Update a controlled field through field.onChange, not setValue
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
  - https://react-hook-form.com/docs/useform/setvalue
---

# Update a controlled field through field.onChange, not setValue

`field.onChange` is the path the controller expects: it updates the value
and runs the touched, dirty and validation logic for that field per `mode`.
`setValue` from inside the render function only sets the value unless told
otherwise, so dirty and validation state lag behind what the user did.

## Bad

```tsx
declare function Rating(props: { value: number; onRate: (stars: number) => void }): ReactNode;

function RatingField() {
  const { control, setValue } = useFormContext<{ stars: number }>();
  return (
    <Controller
      control={control}
      name="stars"
      render={({ field }) => <Rating value={field.value} onRate={(stars) => setValue("stars", stars)} />}
    />
  );
}
```

## Good

```tsx
declare function Rating(props: { value: number; onRate: (stars: number) => void }): ReactNode;

function RatingField() {
  const { control } = useFormContext<{ stars: number }>();
  return (
    <Controller
      control={control}
      name="stars"
      render={({ field }) => <Rating value={field.value} onRate={field.onChange} />}
    />
  );
}
```

## Notes

- `setValue` stays right for a write that does not come from the field
  itself, such as filling a city from a postal code lookup, with
  `{ shouldValidate: true, shouldDirty: true }` when those states matter.

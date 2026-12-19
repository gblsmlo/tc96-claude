---
id: RHF-ERR-05
title: Do not read isValid as the server's acceptance
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/formstate
  - https://react-hook-form.com/docs/useform/seterror
---

# Do not read isValid as the server's acceptance

`isValid` says no error is registered right now. `setError` forces it to
`false` until the next validation overwrites it; with `mode: "onSubmit"` it
can be `false` while `errors` is empty; it is not computed while the form is
disabled. It never says the save worked.

## Bad

```tsx
function SaveNotice() {
  const { formState: { isSubmitted, isValid } } = useFormContext<{ title: string }>();
  return isSubmitted && isValid ? <p role="status">Saved</p> : null;
}
```

## Good

```tsx
function NoteForm({ save }: { save: (title: string) => Promise<void> }) {
  const [saved, setSaved] = useState(false);
  const { register, handleSubmit } = useForm({ defaultValues: { title: "" } });
  const onValid = handleSubmit(async ({ title }) => {
    setSaved(false);
    await save(title);
    setSaved(true);
  });
  return (
    <form onSubmit={onValid}>
      <input {...register("title")} />
      {saved && <p role="status">Saved</p>}
    </form>
  );
}
```

## Notes

- `isSubmitSuccessful` is the library's closest signal, with the cases in
  `../api-useform.md § handleSubmit`.

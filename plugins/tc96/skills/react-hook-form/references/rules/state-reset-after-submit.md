---
id: RHF-STATE-02
aliases: [RHF-STATE-09]
title: Reset after a successful submit in an effect on isSubmitSuccessful, with every caught failure set as an error
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/reset
  - https://react-hook-form.com/docs/useform/handlesubmit
  - https://react-hook-form.com/docs/useform/formstate
---

# Reset after a successful submit in an effect on isSubmitSuccessful, with every caught failure set as an error

The docs say not to call `reset` inside `onValid`: `handleSubmit` updates
the submit state after the handler returns, so a reset there clears the
values but not that state. Reset in an effect that sees
`isSubmitSuccessful`. That flag is `true` only when `onValid` did not throw
and `errors` is empty at the end (run on 7.93.0). So it means "the server
accepted" only if every expected failure that `onValid` catches is turned
into an error with `setError` (`RHF-STATE-09`): a catch that only shows a
toast leaves the flag `true`, and the effect wipes what the user typed.

## Bad

```tsx
declare function saveNote(text: string): Promise<void>;
declare function toast(message: string): void;

function NoteForm() {
  const { register, handleSubmit, reset, formState: { isSubmitSuccessful } } = useForm({ defaultValues: { text: "" } });
  useEffect(() => {
    if (isSubmitSuccessful) reset();
  }, [isSubmitSuccessful, reset]);
  const onValid = handleSubmit(async ({ text }) => {
    try {
      await saveNote(text);
    } catch {
      toast("Could not save"); // isSubmitSuccessful stays true: the effect clears the text
    }
  });
  return <form onSubmit={onValid}><textarea {...register("text")} /></form>;
}
```

## Good

```tsx
declare function saveNote(text: string): Promise<void>;

function NoteForm() {
  const { register, handleSubmit, reset, setError, formState: { isSubmitSuccessful, errors } } = useForm({
    defaultValues: { text: "" },
  });
  useEffect(() => {
    if (isSubmitSuccessful) reset();
  }, [isSubmitSuccessful, reset]);
  const onValid = handleSubmit(async ({ text }) => {
    try {
      await saveNote(text);
    } catch {
      setError("root.save", { type: "server", message: "Could not save" });
    }
  });
  return (
    <form onSubmit={onValid}>
      <textarea {...register("text")} />
      {errors.root?.save && <p role="alert">{errors.root.save.message}</p>}
    </form>
  );
}
```

## Notes

- The outcomes behind it, run on 7.93.0: `../api-useform.md § handleSubmit`.
  The same computation ships in every release checked back to 7.50.
- `reset()` returns to the last values passed to `reset` or `values`, not
  always the first `defaultValues` (`../api-useform.md § Methods`); pass the
  values to reset to when they differ.
- Whether to reset, close or keep the values after a submit, and who owns
  the pending state, is the `react-form` skill's decision; this rule is how
  to reset once that is decided.

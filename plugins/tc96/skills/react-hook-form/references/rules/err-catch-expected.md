---
id: RHF-ERR-03
aliases: [RHF-ERR-01]
title: Catch expected failures inside onValid and show them; never let them throw out of handleSubmit
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/handlesubmit
---

# Catch expected failures inside onValid and show them; never let them throw out of handleSubmit

`handleSubmit` does not swallow errors: when `onValid` throws or rejects,
it rethrows, sets `isSubmitSuccessful` to `false` and adds nothing to
`errors` (run on 7.93.0). An expected failure (a 409, a 422, a declined
card) that escapes becomes an unhandled rejection or reaches an error
boundary, which unmounts the form with what the user typed. Catch the
expected ones and turn them into form errors (`RHF-ERR-01`: the form shows
them); let the unexpected ones throw.

## Bad

```tsx
class ConflictError extends Error {}
declare function saveSlug(slug: string): Promise<void>;

function SlugForm() {
  const { register, handleSubmit } = useForm({ defaultValues: { slug: "" } });
  return (
    <form onSubmit={handleSubmit(async ({ slug }) => { await saveSlug(slug); })}>
      <input {...register("slug")} />
    </form>
  );
}
```

A `ConflictError` from `saveSlug` rejects out of the submit handler.

## Good

```tsx
class ConflictError extends Error {}
declare function saveSlug(slug: string): Promise<void>;

function SlugForm() {
  const { register, handleSubmit, setError, formState: { errors } } = useForm({ defaultValues: { slug: "" } });
  const onValid = handleSubmit(async ({ slug }) => {
    try {
      await saveSlug(slug);
    } catch (error) {
      if (!(error instanceof ConflictError)) throw error;
      setError("slug", { type: "server", message: "This address is taken" });
    }
  });
  return (
    <form onSubmit={onValid}>
      <input {...register("slug")} />
      {errors.slug && <p role="alert">{errors.slug.message}</p>}
    </form>
  );
}
```

## Notes

- Alias of `REACT-ASYNC-09` (an expected error is state, not an exception
  for a boundary); cite that one in a finding that is not only about the form.
- Catching and not calling `setError` leaves `isSubmitSuccessful` `true`
  (`state-reset-after-submit.md`).

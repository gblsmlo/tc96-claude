---
id: RHF-STEP-03
title: Keep the wizard's data in an accumulator outside the step forms and feed it back with values
since: "7.41"
docs:
  - https://react-hook-form.com/advanced-usage#WizardFormFunnel
  - https://react-hook-form.com/docs/useform#values
---

# Keep the wizard's data in an accumulator outside the step forms and feed it back with values

With one form per step, each step's form unmounts when the user moves on.
Going back must show what was typed. Relying on react-hook-form to remember
an unmounted field is fragile; an accumulator in the wizard (state, a store,
the URL) holds each step's submitted data, and the step reads it back
through the `values` option when it mounts again.

## Bad

```tsx
type Contact = { name: string };

function ContactStep({ onNext }: { onNext: (data: Contact) => void }) {
  const { register, handleSubmit } = useForm<Contact>({ defaultValues: { name: "" } });
  return <form onSubmit={handleSubmit(onNext)}><input {...register("name")} /></form>;
}
```

Going back to this step shows an empty field.

## Good

```tsx
type Contact = { name: string };
type Shipping = { city: string };
type Draft = Partial<Contact & Shipping>;

function ContactStep({ draft, onNext }: { draft: Draft; onNext: (data: Contact) => void }) {
  const { register, handleSubmit } = useForm<Contact>({
    defaultValues: { name: "" },
    values: draft.name === undefined ? undefined : { name: draft.name },
  });
  return <form onSubmit={handleSubmit(onNext)}><input {...register("name")} /></form>;
}

function Wizard() {
  const [draft, setDraft] = useState<Draft>({});
  const [step, setStep] = useState(0);
  const advance = (data: Draft) => {
    setDraft((d) => ({ ...d, ...data }));
    setStep((s) => s + 1);
  };
  return step === 0 ? <ContactStep draft={draft} onNext={advance} /> : <button onClick={() => setStep(0)}>Back</button>;
}
```

## Notes

- `values` needs 7.41.0; below it, pass the draft as `defaultValues` and
  remount the step with a `key`.

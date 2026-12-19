---
id: RHF-VAL-10
title: Debounce and cancel a per-field async check, or run it on submit
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#reValidateMode
  - https://react-hook-form.com/docs/useform/seterror
---

# Debounce and cancel a per-field async check, or run it on submit

An I/O check (is this email free, is this coupon valid) inside the schema or
a `validate` runs on every validation of the field; with the default
`reValidateMode: "onChange"` that is one request per keystroke after the
first error. The library neither debounces nor cancels, so a slow old answer
can overwrite a new one. Either add both, or check once on submit and report
through `setError`.

## Bad

```tsx
declare function isCouponValid(code: string): Promise<boolean>;

const checkoutSchema = z.object({
  coupon: z.string().refine(isCouponValid, { error: "Unknown coupon" }),
});

function CheckoutForm() {
  const { register } = useForm({ resolver: zodResolver(checkoutSchema), mode: "onTouched", defaultValues: { coupon: "" } });
  return <input {...register("coupon")} />;
}
```

## Good

```tsx
declare function isCouponValid(code: string): Promise<boolean>;

const checkoutSchema = z.object({ coupon: z.string().max(32) });

function CheckoutForm({ placeOrder }: { placeOrder: (coupon: string) => Promise<void> }) {
  const { register, handleSubmit, setError } = useForm({
    resolver: zodResolver(checkoutSchema),
    mode: "onTouched",
    defaultValues: { coupon: "" },
  });
  const onValid = handleSubmit(async ({ coupon }) => {
    if (coupon && !(await isCouponValid(coupon))) {
      setError("coupon", { type: "server", message: "Unknown coupon" }, { shouldFocus: true });
      return;
    }
    await placeOrder(coupon);
  });
  return <form onSubmit={onValid}><input {...register("coupon")} /></form>;
}
```

## Notes

- Alias of the React rule on cancelling stale requests (`REACT-EFFECT-06`).
- `validatingFields` (7.51.0) shows a spinner on the field being checked.
- The server checks again either way (`core-server-revalidates.md`).

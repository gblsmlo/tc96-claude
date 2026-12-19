---
id: TSF-COMP-02
title: Split a large form with withForm and the shared formOptions
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/form-composition
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/createFormHook
---

# Split a large form with withForm and the shared formOptions

A section of a big form moved into its own component needs the `form` instance with its full
type. Typing the prop by hand (`form: any`, or a `ReturnType<typeof useForm>` without the form's
generics) turns off the field-name checks the split was supposed to keep. `withForm` from the
app's `createFormHook` builds a component whose `form` prop is typed from the same
`formOptions` the parent spreads, with no generics to write.

## Bad

```tsx
function ShippingSection({ form }: { form: any }) {
  return (
    <form.Field name="shipping.zipcode">
      {(field: any) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
    </form.Field>
  );
}
```

A typo in `name` or a number written into a string field compiles.

## Good

```tsx
const { fieldContext, formContext } = createFormHookContexts();

const { useAppForm, withForm } = createFormHook({
  fieldContext,
  formContext,
  fieldComponents: {},
  formComponents: {},
});

const orderFormOptions = formOptions({
  defaultValues: { customer: "", shipping: { street: "", zipcode: "" } },
});

const ShippingSection = withForm({
  ...orderFormOptions,
  props: { title: "Shipping" },
  render: function Render({ form, title }) {
    return (
      <fieldset>
        <legend>{title}</legend>
        <form.AppField name="shipping.zipcode">
          {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
        </form.AppField>
      </fieldset>
    );
  },
});

function OrderForm() {
  const form = useAppForm({ ...orderFormOptions, onSubmit: async ({ value }) => console.log(value) });
  return <ShippingSection form={form} title="Ship to" />;
}
```

## Notes

- `render` is a named `function`, not an arrow: the docs note ESLint's hooks rule does not treat an
  arrow `render` as a component.
- The `defaultValues` given to `withForm` are used only for types.
- A group of fields reused across different forms (an address in "billing" and "shipping") is
  `withFieldGroup`, mounted at a path with `fields="billing"` (`../composition.md § withFieldGroup`).
- When the form cannot be passed as a prop (a router `<Outlet />`), `useTypedAppFormContext` reads
  it from context, without the type check `withForm` gives; the docs call it a last resort
  (`../composition.md § Context fallback`).

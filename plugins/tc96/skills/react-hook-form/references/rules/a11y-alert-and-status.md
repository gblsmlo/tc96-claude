---
id: RHF-A11Y-02
title: Give error messages role="alert" and success messages role="status"
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#AccessibilityA11y
---

# Give error messages role="alert" and success messages role="status"

`role="alert"` interrupts the screen reader to announce the message as soon
as it appears, which an error after submit needs. A success confirmation does
not need to interrupt; `role="status"` waits for a pause. Swapping them
either hides the error or shouts the success.

## Bad

```tsx
function SubmitFeedback({ saved, serverError }: { saved: boolean; serverError?: string }) {
  return (
    <>
      {serverError && <p className="error">{serverError}</p>}
      {saved && <p role="alert">Saved</p>}
    </>
  );
}
```

## Good

```tsx
function SubmitFeedback({ saved, serverError }: { saved: boolean; serverError?: string }) {
  return (
    <>
      {serverError && <p role="alert">{serverError}</p>}
      {saved && <p role="status">Saved</p>}
    </>
  );
}
```

## Notes

- The element with the role is rendered when the message appears; a live
  region that exists with empty text and then fills works too.

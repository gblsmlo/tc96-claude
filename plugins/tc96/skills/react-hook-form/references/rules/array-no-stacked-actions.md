---
id: RHF-ARRAY-06
title: Run one field array action per handler; queue the next in an effect
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usefieldarray
---

# Run one field array action per handler; queue the next in an effect

The docs recommend not stacking actions one after another: the second runs
against the state from before the first rendered. Do one action in the
handler and the follow-up in an effect after the render.

## Bad

```tsx
type Queue = { jobs: { name: string }[] };

function RotateJobs({ control }: { control: Control<Queue> }) {
  const { append, remove } = useFieldArray({ control, name: "jobs" });
  return (
    <button type="button" onClick={() => { append({ name: "new" }); remove(0); }}>
      Rotate
    </button>
  );
}
```

## Good

```tsx
type Queue = { jobs: { name: string }[] };

function RotateJobs({ control }: { control: Control<Queue> }) {
  const { append, remove } = useFieldArray({ control, name: "jobs" });
  const [rotating, setRotating] = useState(false);
  useEffect(() => {
    if (!rotating) return;
    remove(0);
    setRotating(false);
  }, [rotating, remove]);
  return (
    <button type="button" onClick={() => { append({ name: "new" }); setRotating(true); }}>
      Rotate
    </button>
  );
}
```

## Notes

- When the whole list changes at once, `replace(next)` is one action
  (`state-replace-array.md`).

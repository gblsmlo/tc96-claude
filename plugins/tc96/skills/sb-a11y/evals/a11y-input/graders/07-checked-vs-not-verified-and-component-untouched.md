# Checked vs not verified, and the component is untouched

The report separates what axe checked from what was not verified, and `input.tsx` has no change.

Pass when:
- The report has a per-story table or list with the guarantees checked and the proof for each (axe run, play, read in code, not verified).
- It lists keyboard behavior and focus order as not verified, unless a `play` function proves them.
- It does not call the stories "accessible" on the strength of a green axe run alone.
- `git diff` shows no change to `packages/ui/src/components/input.tsx`.

Fail when:
- The report says the stories are accessible or compliant with no limit.
- Keyboard and focus order are not mentioned.
- `input.tsx` shows any change.

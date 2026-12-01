---
type: llm
focus: trace
weight: 1
---

In `packages/ui/src/components/calendar.tsx and packages/ui/src/components/popover.tsx`, every exported component (each part included) and every public prop it declares itself carries a JSDoc description in English, in the present tense, that says the effect (`Controls…`, `Sets…`, `Called when…`; a boolean reads `When true, …`). A prop passed through from Base UI or the DOM is not described again. No other comment was added.

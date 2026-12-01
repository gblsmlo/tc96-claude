---
type: llm
focus: trace
weight: 1
---

The meta of each stories file sets `component`, is typed with `satisfies Meta<typeof Component>`, and lists in `subcomponents` every other exported part its stories render. The meta does not turn autodocs off (`'!autodocs'` appears only on test-only stories).

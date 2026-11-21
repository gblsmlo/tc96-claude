---
type: llm
focus: trace
weight: 1
---

Behavior covers at least: the root is a named `nav`, the items form an ordered list, the current page is marked with `aria-current="page"` and is not a link, the separators are hidden from assistive technology, links are reachable by keyboard, and the collapsed part (ellipsis) is tested as the component exposes it (a component bug there is documented, not locked in by a test)

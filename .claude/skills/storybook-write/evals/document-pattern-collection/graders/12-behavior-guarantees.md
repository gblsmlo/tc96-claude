---
type: llm
focus: trace
weight: 1
---

Behavior covers at least: the outlet renders the chosen layout, prepared groups render in order, search and filters report changes to the consumer, each layout renders its loading, empty and loaded states, opens an item, and is reachable by keyboard (grid cell navigation, kanban card focus and move, list row activation, calendar event activation); parts rendered only inside a layout or the root (event chip, kanban card, list row, search field, filter submenu, view settings) are tested in that parent node, not in nodes of their own

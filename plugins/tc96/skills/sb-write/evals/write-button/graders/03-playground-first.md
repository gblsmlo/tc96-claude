# Playground is the first export

Pass when:
- The first story export is `Playground`.
- It has no overrides and no `render`: `export const Playground: Story = {}`.
- Shared defaults (`children`, `onClick: fn()`) are in the meta `args`, not in `Playground`.

Fail when:
- Another export comes first.
- `Playground` sets `args` or a `render`.
- The default `args` are repeated in every story.

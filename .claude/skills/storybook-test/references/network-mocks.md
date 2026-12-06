# Network mocks: a `ProjectList` block

A block that fetches `/api/projects`. Confirm each import in the installed `msw` and `msw-storybook-addon` first (see SKILL.md). This is the version 3 form.

The handlers are named by state. The stories that use them are Behavior stories named by what each state guarantees; their names and page are `storybook-write`'s. The data reuses the type the server exports (`SB-MOCK-07`).

```ts
// project-list.mocks.ts
import { delay, http, HttpResponse } from 'msw'
import type { Project } from '<the package that exports the API types>'

const projects: Project[] = [
  { id: '1', name: 'Website redesign' },
  { id: '2', name: 'Mobile app' },
]

export const handlers = {
  loaded: http.get('/api/projects', () => HttpResponse.json(projects)),
  loading: http.get('/api/projects', async () => {
    await delay('infinite')
    return HttpResponse.json(projects)
  }),
  error: http.get('/api/projects', () =>
    HttpResponse.json({ message: 'Server error' }, { status: 500 }),
  ),
  empty: http.get('/api/projects', () => HttpResponse.json([])),
}
```

```tsx
// behavior.stories.tsx (the meta and the Story type are as in the existing file)
import { expect } from 'storybook/test'
import { handlers } from './project-list.mocks.ts'

export const ShowsTheLoadedProjects: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.loaded)
  },
  play: async ({ canvas }) => {
    await expect(await canvas.findByText('Website redesign')).toBeVisible()
  },
}

export const LoadingKeepsTheListBusy: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.loading)
  },
  play: async ({ canvas }) => {
    await expect(await canvas.findByRole('list')).toHaveAttribute('aria-busy', 'true')
  },
}

export const ErrorOffersARetry: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.error)
  },
  play: async ({ canvas }) => {
    await expect(await canvas.findByRole('button', { name: 'Retry' })).toBeVisible()
  },
}

export const EmptyShowsTheEmptyMessage: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.empty)
  },
  play: async ({ canvas }) => {
    await expect(await canvas.findByText('No projects yet')).toBeVisible()
  },
}
```

Each first query is `findBy…`, because the response arrives after the render (`SB-TEST-10`). The plays assume the block marks its list `aria-busy` while loading, shows each project's name and offers a Retry button; read the component and assert what it really renders.

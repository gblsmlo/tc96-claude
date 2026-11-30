# Network mocks: a `ProjectList` block

A block that fetches `/api/projects`. Confirm each import in the installed `msw` and `msw-storybook-addon` first (see SKILL.md). This is the version 3 form.

```ts
// project-list.mocks.ts
import { delay, http, HttpResponse } from 'msw'
import type { Project } from './project-list.tsx'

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

```ts
// project-list.stories.tsx (the meta and the Story type are as in the existing file)
import { handlers } from './project-list.mocks.ts'

export const Default: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.loaded)
  },
}

export const Loading: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.loading)
  },
}

export const ErrorState: Story = {
  name: 'Error',
  beforeEach({ msw }) {
    msw.use(handlers.error)
  },
}

export const Empty: Story = {
  beforeEach({ msw }) {
    msw.use(handlers.empty)
  },
}
```

---
description: "Stories of a component that fetches: mock setup and the decision to make first."
---

# Network mocks: stories of a component that fetches

Only for a component that fetches. One that takes its data by props needs
none of this.

## Decide first

| The project… | Do |
| --- | --- |
| has a mock setup (read the preview and one story already mocked) | Use its place for handlers and its way of attaching them (a parameter, or the story's `beforeEach`). |
| rules that a fetching component gets prepared props instead of a mock | Follow it; write no handler. |
| has no mock setup | No story. Report it and propose the setup, or moving the request up (a component suggestion). Never install or configure it silently. |

The usual setup is MSW with `msw-storybook-addon`. Read
`node_modules/msw-storybook-addon/README.md` of the installed version: how
a story declares its handlers changed between major versions.

## One response per state

| Story | Response |
| --- | --- |
| `Default` (filled) | the loaded data |
| `Loading` | a response that never arrives: `await delay('infinite')` |
| `Error` | status 500, or `HttpResponse.error()` for a network failure |
| `Empty` | an empty list |

With no place set by the project, the handlers go in
`<component>-fixtures`, one per state, named like the stories. The mocked
data is typed with the type the component uses, so a change in the API
type breaks the mock at type-check time.

```ts
// members-fixtures.ts
import { delay, http, HttpResponse } from 'msw'
import type { Member } from '<the type the component uses>'

const list: Member[] = [{ id: '1', name: 'Ana Lima' }]

export const members = http.get('/api/members', () => HttpResponse.json(list))
export const membersEmpty = http.get('/api/members', () => HttpResponse.json([]))
export const membersError = http.get('/api/members', () =>
  HttpResponse.json({ message: 'Failed' }, { status: 500 })
)
export const membersLoading = http.get('/api/members', async () => {
  await delay('infinite')
  return HttpResponse.json(list)
})
```

## Rules

- Every request a story makes is answered by a handler: no running API,
  real URL or seeded database.
- Mock at the network. Never swap the component's fetch function, and
  never import the API client, a server function or a `.server` file into
  a story.
- Handlers are declared per story and reset between stories.
- Loading and error come from the mock, never from a real delay.
- Find how the project treats a request no handler matches. When it lets
  the request through (`onUnhandledRequest: 'bypass'`), a missing handler
  fails silently: after writing, run the story tests and check that no
  request error appears in the output.

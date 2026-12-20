---
description: The canonical code of the react skill: one small chat app in React 19 and its tests, each section naming the REACT-* rules it applies.
---

# React examples

Checked with `tsc --noEmit` and `bun test` on react 19.3.1, typescript 5.9.3,
bun 1.5.0-canary.1, @testing-library/react 16.3.3 and
@happy-dom/global-registrator 21.0.4. A project file that differs wins.

Not shown: `REACT-CALL-01`, `REACT-EFFECT-06`, `-10`, `-11`,
`REACT-STATE-04`, `-08`, `REACT-REF-06` to `-08`, `REACT-PAT-05`, `-10`, `-12`,
`REACT-RSC-10`, `REACT-DOM-02`, `-05`, `-07`. Under bun the RSC directives do
nothing, so § 10 is checked by types only.

## Contents

1. Purity, derived values and keys
2. Ownership and a reset by key
3. An Effect that synchronizes
4. An external store
5. A custom hook with stable actions
6. A shared provider and refs
7. A ref callback with cleanup
8. A reducer for states that cannot coexist
9. Suspense, Error Boundary and `use`
10. Server Components and a server function
11. Entrypoints: createRoot, hydrateRoot, streaming
12. Tests

## 1. Purity, derived values and keys

Rules: `REACT-PURE-01`, `REACT-PURE-03`, `REACT-PAT-01`, `REACT-PAT-11`,
`REACT-HOOK-05`, `REACT-STATE-01`.

`src/contacts/contacts.ts`:

```ts
export type Contact = { id: string; name: string }

export function visibleContacts(contacts: readonly Contact[], query: string): Contact[] {
  const needle = query.trim().toLowerCase()
  return contacts
    .filter((contact) => contact.name.toLowerCase().includes(needle))
    .toSorted((a, b) => a.name.localeCompare(b.name))
}
```

`src/contacts/contact-list.tsx`:

```tsx
import { useState } from 'react'
import { type Contact, visibleContacts } from './contacts'

type ContactListProps = {
  contacts: readonly Contact[]
  onSelect: (id: string) => void
}

function ContactRow({ contact, onSelect }: { contact: Contact; onSelect: (id: string) => void }) {
  const [pinned, setPinned] = useState(false)
  return (
    <li>
      <button type="button" onClick={() => onSelect(contact.id)}>
        {contact.name}
      </button>
      <button type="button" aria-pressed={pinned} aria-label={`Pin ${contact.name}`} onClick={() => setPinned((value) => !value)}>
        Pin
      </button>
    </li>
  )
}

export function ContactList({ contacts, onSelect }: ContactListProps) {
  const [query, setQuery] = useState('')
  const visible = visibleContacts(contacts, query)

  return (
    <section>
      <input aria-label="Search contacts" value={query} onChange={(event) => setQuery(event.target.value)} />
      <p>
        {visible.length} of {contacts.length}
      </p>
      <ul>
        {visible.map((contact) => (
          <ContactRow key={contact.id} contact={contact} onSelect={onSelect} />
        ))}
      </ul>
    </section>
  )
}
```

## 2. Ownership and a reset by key

Rules: `REACT-PAT-02`, `REACT-PAT-01`, `REACT-HK-03`, `REACT-EFFECT-05`,
`REACT-UTIL-01`.

`src/contacts/contacts-screen.tsx`:

```tsx
import { useState } from 'react'
import { ContactEditor } from './contact-editor'
import { ContactList } from './contact-list'
import type { Contact } from './contacts'

export function ContactsScreen({ initialContacts }: { initialContacts: readonly Contact[] }) {
  const [contacts, setContacts] = useState(initialContacts)
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const selected = contacts.find((contact) => contact.id === selectedId) ?? null

  function rename(id: string, name: string) {
    setContacts((current) => current.map((contact) => (contact.id === id ? { ...contact, name } : contact)))
  }

  return (
    <>
      <ContactList contacts={contacts} onSelect={setSelectedId} />
      {selected ? <ContactEditor key={selected.id} contact={selected} onRename={rename} /> : null}
    </>
  )
}
```

`src/contacts/contact-editor.tsx`:

```tsx
import { useId, useState } from 'react'
import type { Contact } from './contacts'

type ContactEditorProps = {
  contact: Contact
  onRename: (id: string, name: string) => void
}

export function ContactEditor({ contact, onRename }: ContactEditorProps) {
  const id = useId()
  const [name, setName] = useState(contact.name)
  const trimmed = name.trim()

  return (
    <section aria-labelledby={`${id}-title`}>
      <h2 id={`${id}-title`}>Edit {contact.name}</h2>
      <label htmlFor={`${id}-name`}>Name</label>
      <input id={`${id}-name`} value={name} onChange={(event) => setName(event.target.value)} />
      <button type="button" disabled={trimmed === ''} onClick={() => onRename(contact.id, trimmed)}>
        Save
      </button>
    </section>
  )
}
```

## 3. An Effect that synchronizes

Rules: `REACT-EFFECT-01`, `REACT-EFFECT-02`, `REACT-EFFECT-09`,
`REACT-PURE-02`.

`src/chat/connection.ts`:

```ts
export type ChatServer = {
  open: Map<string, number>
  opened: number
}

export function createChatServer(): ChatServer {
  return { open: new Map(), opened: 0 }
}

export function connect(server: ChatServer, roomId: string, onConnected: () => void): () => void {
  server.opened += 1
  server.open.set(roomId, (server.open.get(roomId) ?? 0) + 1)
  const timer = setTimeout(onConnected, 0)

  return () => {
    clearTimeout(timer)
    const remaining = (server.open.get(roomId) ?? 1) - 1
    if (remaining === 0) server.open.delete(roomId)
    else server.open.set(roomId, remaining)
  }
}
```

`src/chat/chat-room.tsx`:

```tsx
import { useEffect, useEffectEvent } from 'react'
import { type ChatServer, connect } from './connection'

export type Theme = 'light' | 'dark'

type ChatRoomProps = {
  server: ChatServer
  roomId: string
  theme: Theme
  onConnected: (roomId: string, theme: Theme) => void
}

export function ChatRoom({ server, roomId, theme, onConnected }: ChatRoomProps) {
  const notifyConnected = useEffectEvent(() => onConnected(roomId, theme))

  useEffect(() => {
    return connect(server, roomId, () => notifyConnected())
  }, [server, roomId])

  return <h2>Room {roomId}</h2>
}
```

## 4. An external store

Rules: `REACT-HK-05`, `REACT-UTIL-04`, `REACT-HOOK-04`.

`src/chat/use-online-status.ts`:

```ts
import { useSyncExternalStore } from 'react'

function subscribe(onChange: () => void) {
  window.addEventListener('online', onChange)
  window.addEventListener('offline', onChange)
  return () => {
    window.removeEventListener('online', onChange)
    window.removeEventListener('offline', onChange)
  }
}

export function useOnlineStatus(): boolean {
  return useSyncExternalStore(
    subscribe,
    () => navigator.onLine,
    () => true,
  )
}
```

## 5. A custom hook with stable actions

Rules: `REACT-HK-04`, `REACT-STATE-01`, `REACT-HOOK-06`.

`src/chat/use-unread-count.ts`:

```ts
import { useCallback, useState } from 'react'

export function useUnreadCount() {
  const [count, setCount] = useState(0)
  const increment = useCallback(() => setCount((current) => current + 1), [])
  const clear = useCallback(() => setCount(0), [])
  return { count, increment, clear }
}
```

## 6. A shared provider and refs

Rules: `REACT-HK-01`, `REACT-HK-02`, `REACT-STATE-07`, `REACT-REF-01`,
`REACT-REF-02`, `REACT-REF-03`, `REACT-PAT-04`.

`src/chat/message-field.tsx`:

```tsx
import type { ComponentPropsWithRef } from 'react'

type MessageFieldProps = ComponentPropsWithRef<'textarea'> & { label: string }

export function MessageField({ label, ref, ...props }: MessageFieldProps) {
  return (
    <label>
      {label}
      <textarea ref={ref} rows={2} {...props} />
    </label>
  )
}
```

`src/chat/composer.tsx`:

```tsx
import { createContext, type ReactNode, type RefObject, useContext, useEffect, useMemo, useRef, useState } from 'react'
import { MessageField } from './message-field'

type ComposerValue = {
  state: { draft: string }
  actions: { setDraft: (draft: string) => void; send: () => void; quote: (text: string) => void }
  meta: { inputRef: RefObject<HTMLTextAreaElement | null> }
}

const ComposerContext = createContext<ComposerValue | null>(null)

export function useComposer(): ComposerValue {
  const value = useContext(ComposerContext)
  if (!value) throw new Error('useComposer must be called under <ComposerProvider>')
  return value
}

type ComposerProviderProps = {
  onSend: (text: string) => void
  children: ReactNode
}

export function ComposerProvider({ onSend, children }: ComposerProviderProps) {
  const [draft, setDraft] = useState('')
  const inputRef = useRef<HTMLTextAreaElement>(null)
  const latestOnSend = useRef(onSend)

  useEffect(() => {
    latestOnSend.current = onSend
  })

  const value = useMemo<ComposerValue>(
    () => ({
      state: { draft },
      actions: {
        setDraft,
        send: () => {
          const text = draft.trim()
          if (text === '') return
          latestOnSend.current(text)
          setDraft('')
        },
        quote: (text) => {
          setDraft((current) => `> ${text}\n${current}`)
          inputRef.current?.focus()
        },
      },
      meta: { inputRef },
    }),
    [draft],
  )

  return <ComposerContext value={value}>{children}</ComposerContext>
}

export function ComposerInput() {
  const { state, actions, meta } = useComposer()
  return (
    <MessageField
      label="Message"
      ref={meta.inputRef}
      value={state.draft}
      onChange={(event) => actions.setDraft(event.target.value)}
    />
  )
}

export function SendButton() {
  const { state, actions } = useComposer()
  return (
    <button type="button" disabled={state.draft.trim() === ''} onClick={actions.send}>
      Send
    </button>
  )
}
```

## 7. A ref callback with cleanup

Rules: `REACT-REF-04`.

`src/chat/message-list.tsx`:

```tsx
export type Message = { id: string; text: string }

function keepScrolledToBottom(node: HTMLOListElement) {
  const observer = new MutationObserver(() => {
    node.scrollTop = node.scrollHeight
  })
  observer.observe(node, { childList: true })
  return () => observer.disconnect()
}

export function MessageList({ messages }: { messages: readonly Message[] }) {
  return (
    <ol ref={keepScrolledToBottom} aria-label="Messages">
      {messages.map((message) => (
        <li key={message.id}>{message.text}</li>
      ))}
    </ol>
  )
}
```

## 8. A reducer for states that cannot coexist

Rules: `REACT-STATE-06`, `REACT-PURE-02`, `REACT-ASYNC-09`.

`src/chat/upload.ts`:

```ts
export type UploadState =
  | { status: 'idle' }
  | { status: 'uploading'; sent: number }
  | { status: 'failed'; message: string }
  | { status: 'done'; url: string }

export type UploadAction =
  | { type: 'start' }
  | { type: 'progress'; sent: number }
  | { type: 'fail'; message: string }
  | { type: 'succeed'; url: string }

export function uploadReducer(state: UploadState, action: UploadAction): UploadState {
  switch (action.type) {
    case 'start':
      return { status: 'uploading', sent: 0 }
    case 'progress':
      return state.status === 'uploading' ? { status: 'uploading', sent: action.sent } : state
    case 'fail':
      return { status: 'failed', message: action.message }
    case 'succeed':
      return { status: 'done', url: action.url }
  }
}
```

`src/chat/upload-button.tsx`:

```tsx
import { useReducer } from 'react'
import { uploadReducer } from './upload'

export type UploadResult = { ok: true; url: string } | { ok: false; message: string }

type UploadButtonProps = {
  upload: (onProgress: (sent: number) => void) => Promise<UploadResult>
}

export function UploadButton({ upload }: UploadButtonProps) {
  const [state, dispatch] = useReducer(uploadReducer, { status: 'idle' })

  async function handleClick() {
    dispatch({ type: 'start' })
    try {
      const result = await upload((sent) => dispatch({ type: 'progress', sent }))
      dispatch(result.ok ? { type: 'succeed', url: result.url } : { type: 'fail', message: result.message })
    } catch {
      dispatch({ type: 'fail', message: 'The upload stopped. Try again.' })
    }
  }

  return (
    <div>
      <button type="button" disabled={state.status === 'uploading'} onClick={handleClick}>
        Attach
      </button>
      {state.status === 'uploading' ? <progress value={state.sent} max={100} /> : null}
      {state.status === 'failed' ? <p role="alert">{state.message}</p> : null}
      {state.status === 'done' ? <a href={state.url}>Attachment</a> : null}
    </div>
  )
}
```

## 9. Suspense, Error Boundary and `use`

Rules: `REACT-ASYNC-01`, `REACT-ASYNC-02`, `REACT-ASYNC-04`, `REACT-ASYNC-05`,
`REACT-ASYNC-06`, `REACT-ASYNC-08`, `REACT-ASYNC-09`, `REACT-ASYNC-10`,
`REACT-ASYNC-11`, `REACT-PAT-06`.

`src/profile/profile-cache.ts`:

```ts
export type Profile = { id: string; name: string; bio: string }
export type ProfileLoader = (id: string) => Promise<Profile | null>

const cache = new Map<string, Promise<Profile | null>>()

export function readProfile(id: string, load: ProfileLoader): Promise<Profile | null> {
  let promise = cache.get(id)
  if (!promise) {
    promise = load(id)
    cache.set(id, promise)
  }
  return promise
}

export function forgetProfile(id: string): void {
  cache.delete(id)
}
```

`src/profile/profile-activity.tsx`:

```tsx
export default function ProfileActivity({ id }: { id: string }) {
  return <p>No activity yet for {id}.</p>
}
```

`src/profile/profile-panel.tsx`:

```tsx
import { lazy, Suspense, use, useState, useTransition } from 'react'
import { ErrorBoundary } from 'react-error-boundary'
import { forgetProfile, type Profile, type ProfileLoader, readProfile } from './profile-cache'

const ProfileActivity = lazy(() => import('./profile-activity'))

const regionStyle = { minHeight: 96 }

function ProfileSkeleton() {
  return (
    <div aria-busy="true" style={regionStyle}>
      Loading profile…
    </div>
  )
}

function ProfileCard({ profile }: { profile: Promise<Profile | null> }) {
  const value = use(profile)
  if (!value) return <p style={regionStyle}>This profile does not exist.</p>
  return (
    <article style={regionStyle}>
      <h2>{value.name}</h2>
      <p>{value.bio}</p>
    </article>
  )
}

function ProfileAbout({ id, load }: { id: string; load: ProfileLoader }) {
  return <ProfileCard profile={readProfile(id, load)} />
}

type Tab = 'about' | 'activity'

export function ProfilePanel({ id, load }: { id: string; load: ProfileLoader }) {
  const [tab, setTab] = useState<Tab>('about')
  const [isPending, startTransition] = useTransition()

  function show(next: Tab) {
    startTransition(() => setTab(next))
  }

  return (
    <section aria-busy={isPending}>
      <nav>
        <button type="button" aria-pressed={tab === 'about'} onClick={() => show('about')}>
          About
        </button>
        <button type="button" aria-pressed={tab === 'activity'} onClick={() => show('activity')}>
          Activity
        </button>
      </nav>
      <ErrorBoundary
        resetKeys={[id]}
        fallbackRender={({ resetErrorBoundary }) => (
          <div role="alert" style={regionStyle}>
            <p>Could not load the profile.</p>
            <button
              type="button"
              onClick={() => {
                forgetProfile(id)
                resetErrorBoundary()
              }}
            >
              Try again
            </button>
          </div>
        )}
      >
        <Suspense fallback={<ProfileSkeleton />}>
          {tab === 'about' ? <ProfileAbout id={id} load={load} /> : <ProfileActivity id={id} />}
        </Suspense>
      </ErrorBoundary>
    </section>
  )
}
```

## 10. Server Components and a server function

Rules: `REACT-RSC-02`, `REACT-RSC-03`, `REACT-RSC-04`, `REACT-RSC-06`,
`REACT-RSC-08`, `REACT-RSC-09`, `REACT-PAT-04`.

`src/server-components/notes-store.ts`:

```ts
import { cache } from 'react'

type NoteRow = { id: string; ownerId: string; title: string; body: string; shareToken: string }
export type NoteView = { id: string; title: string; body: string }

const rows = new Map<string, NoteRow>([
  ['n1', { id: 'n1', ownerId: 'u1', title: 'Groceries', body: 'Milk, eggs', shareToken: 'secret-1' }],
  ['n2', { id: 'n2', ownerId: 'u2', title: 'Plans', body: 'Trip in May', shareToken: 'secret-2' }],
])

let signedInUserId: string | null = null

export function signInAs(userId: string | null): void {
  signedInUserId = userId
}

export async function currentUser(): Promise<{ id: string } | null> {
  return signedInUserId ? { id: signedInUserId } : null
}

export const listNotes = cache(async (ownerId: string): Promise<NoteView[]> => {
  return [...rows.values()]
    .filter((row) => row.ownerId === ownerId)
    .map(({ id, title, body }) => ({ id, title, body }))
})

export async function findNoteRow(id: string): Promise<NoteRow | undefined> {
  return rows.get(id)
}

export async function saveNoteTitle(id: string, title: string): Promise<NoteView> {
  const row = rows.get(id)
  if (!row) throw new Error(`note ${id} vanished`)
  const next = { ...row, title }
  rows.set(id, next)
  return { id: next.id, title: next.title, body: next.body }
}
```

`src/server-components/notes-page.tsx`:

```tsx
import { NoteToggle } from './note-toggle'
import { listNotes } from './notes-store'

export async function NotesPage({ userId }: { userId: string }) {
  const notes = await listNotes(userId)
  return (
    <ul>
      {notes.map((note) => (
        <li key={note.id}>
          <NoteToggle title={note.title}>
            <p>{note.body}</p>
          </NoteToggle>
        </li>
      ))}
    </ul>
  )
}
```

`src/server-components/note-toggle.tsx`:

```tsx
'use client'

import { type ReactNode, useState } from 'react'

export function NoteToggle({ title, children }: { title: string; children: ReactNode }) {
  const [open, setOpen] = useState(false)
  return (
    <div>
      <button type="button" aria-expanded={open} onClick={() => setOpen((value) => !value)}>
        {title}
      </button>
      {open ? children : null}
    </div>
  )
}
```

`src/server-components/rename-note.ts`:

```ts
'use server'

import { z } from 'zod'
import { currentUser, findNoteRow, type NoteView, saveNoteTitle } from './notes-store'

const RenameNoteInput = z.object({
  noteId: z.string().min(1),
  title: z.string().trim().min(1).max(120),
})

export type RenameNoteResult =
  | { ok: true; note: NoteView }
  | { ok: false; error: 'unauthenticated' | 'invalid' | 'not-found' }

export async function renameNote(input: unknown): Promise<RenameNoteResult> {
  const user = await currentUser()
  if (!user) return { ok: false, error: 'unauthenticated' }

  const parsed = RenameNoteInput.safeParse(input)
  if (!parsed.success) return { ok: false, error: 'invalid' }

  const row = await findNoteRow(parsed.data.noteId)
  if (!row || row.ownerId !== user.id) return { ok: false, error: 'not-found' }

  return { ok: true, note: await saveNoteTitle(row.id, parsed.data.title) }
}
```

## 11. Entrypoints: createRoot, hydrateRoot, streaming

Rules: `REACT-DOM-01`, `REACT-DOM-03`, `REACT-DOM-04`, `REACT-DOM-06`,
`REACT-UTIL-01`.

`src/entry/app.tsx`:

```tsx
import { useOnlineStatus } from '../chat/use-online-status'
import type { Contact } from '../contacts/contacts'
import { ContactsScreen } from '../contacts/contacts-screen'

const seedContacts: readonly Contact[] = [
  { id: 'c1', name: 'Bea' },
  { id: 'c2', name: 'Ana' },
]

function OnlineBadge() {
  const online = useOnlineStatus()
  return <p role="status">{online ? 'Online' : 'Offline'}</p>
}

export function App() {
  return (
    <main>
      <OnlineBadge />
      <ContactsScreen initialContacts={seedContacts} />
    </main>
  )
}
```

`src/entry/main.tsx`:

```tsx
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { App } from './app'

const container = document.getElementById('root')
if (!container) throw new Error('index.html has no #root element')

createRoot(container).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
```

`src/entry/render-server.tsx`:

```tsx
import { StrictMode } from 'react'
import { renderToReadableStream } from 'react-dom/server'
import { App } from './app'

export function renderApp(): Promise<ReadableStream> {
  return renderToReadableStream(
    <StrictMode>
      <App />
    </StrictMode>,
  )
}
```

`src/entry/hydrate.tsx`:

```tsx
import { StrictMode } from 'react'
import { hydrateRoot, type Root } from 'react-dom/client'
import { App } from './app'

export function hydrateApp(container: Element, onRecoverableError?: (error: unknown) => void): Root {
  return hydrateRoot(
    container,
    <StrictMode>
      <App />
    </StrictMode>,
    { onRecoverableError },
  )
}
```

## 12. Tests

`bunfig.toml`:

```toml
[test]
preload = ["./happydom.ts"]
```

`happydom.ts`:

```ts
import { GlobalRegistrator } from '@happy-dom/global-registrator'

GlobalRegistrator.register()
```

`src/contacts/contacts.test.tsx`:

```tsx
import { afterEach, describe, expect, test } from 'bun:test'
import { cleanup, fireEvent, render, screen } from '@testing-library/react'
import { ContactList } from './contact-list'
import { type Contact, visibleContacts } from './contacts'
import { ContactsScreen } from './contacts-screen'

afterEach(cleanup)

const bea: Contact = { id: 'c1', name: 'Bea' }
const ana: Contact = { id: 'c2', name: 'Ana' }

describe('visibleContacts', () => {
  test('filters and sorts without touching its input', () => {
    const input = Object.freeze([bea, ana])
    expect(visibleContacts(input, '').map((contact) => contact.name)).toEqual(['Ana', 'Bea'])
    expect(visibleContacts(input, 'be')).toEqual([bea])
    expect(input).toEqual([bea, ana])
  })
})

describe('ContactList', () => {
  test('row state follows the contact when the order changes', () => {
    const { rerender } = render(<ContactList contacts={[bea]} onSelect={() => {}} />)
    fireEvent.click(screen.getByRole('button', { name: 'Pin Bea' }))

    rerender(<ContactList contacts={[bea, ana]} onSelect={() => {}} />)

    expect(screen.getByRole('button', { name: 'Pin Ana' }).getAttribute('aria-pressed')).toBe('false')
    expect(screen.getByRole('button', { name: 'Pin Bea' }).getAttribute('aria-pressed')).toBe('true')
  })
})

describe('ContactsScreen', () => {
  test('a new contact resets the draft, and Save renames in the list', () => {
    render(<ContactsScreen initialContacts={[bea, ana]} />)

    fireEvent.click(screen.getByRole('button', { name: 'Ana' }))
    fireEvent.change(screen.getByLabelText('Name'), { target: { value: 'Anna' } })
    fireEvent.click(screen.getByRole('button', { name: 'Bea' }))
    expect((screen.getByLabelText('Name') as HTMLInputElement).value).toBe('Bea')

    fireEvent.change(screen.getByLabelText('Name'), { target: { value: 'Beatriz' } })
    fireEvent.click(screen.getByRole('button', { name: 'Save' }))
    expect(screen.getByRole('button', { name: 'Beatriz' })).toBeDefined()
    expect(screen.getByRole('heading', { name: 'Edit Beatriz' })).toBeDefined()
  })
})
```

`src/chat/chat-room.test.tsx`:

```tsx
import { afterEach, expect, mock, test } from 'bun:test'
import { act, cleanup, render } from '@testing-library/react'
import { StrictMode } from 'react'
import { ChatRoom } from './chat-room'
import { createChatServer } from './connection'

afterEach(cleanup)

const tick = () => act(() => new Promise((resolve) => setTimeout(resolve, 0)))

test('one connection per room, even when StrictMode runs the Effect twice', () => {
  const server = createChatServer()
  const { unmount } = render(
    <StrictMode>
      <ChatRoom server={server} roomId="general" theme="light" onConnected={() => {}} />
    </StrictMode>,
  )
  expect([...server.open]).toEqual([['general', 1]])

  unmount()
  expect(server.open.size).toBe(0)
})

test('a new theme does not reconnect, and the notice reads the latest theme', async () => {
  const server = createChatServer()
  const onConnected = mock((_roomId: string, _theme: string) => {})
  const { rerender } = render(<ChatRoom server={server} roomId="general" theme="light" onConnected={onConnected} />)

  rerender(<ChatRoom server={server} roomId="general" theme="dark" onConnected={onConnected} />)
  await tick()

  expect(server.opened).toBe(1)
  expect(onConnected.mock.calls).toEqual([['general', 'dark']])
})

test('a new room disconnects the old one first', () => {
  const server = createChatServer()
  const { rerender } = render(<ChatRoom server={server} roomId="general" theme="light" onConnected={() => {}} />)

  rerender(<ChatRoom server={server} roomId="random" theme="light" onConnected={() => {}} />)

  expect([...server.open.keys()]).toEqual(['random'])
})
```

`src/profile/profile-panel.test.tsx`:

```tsx
import { afterEach, beforeEach, expect, spyOn, test } from 'bun:test'
import { act, cleanup, fireEvent, render, screen } from '@testing-library/react'
import type { ReactNode } from 'react'
import { forgetProfile, type Profile } from './profile-cache'
import { ProfilePanel } from './profile-panel'

const id = 'p1'
const ana: Profile = { id, name: 'Ana', bio: 'Writes the release notes.' }

// React queues the retry of a suspended render on act's queue, so a render or
// an event that suspends runs inside an awaited act.
const renderAsync = (ui: ReactNode) => act(async () => void render(ui))
const clickAsync = (element: HTMLElement) => act(async () => void fireEvent.click(element))

beforeEach(() => forgetProfile(id))
afterEach(cleanup)

test('shows the skeleton, then the profile', async () => {
  const pending = Promise.withResolvers<Profile | null>()
  await renderAsync(<ProfilePanel id={id} load={() => pending.promise} />)
  expect(screen.getByText('Loading profile…')).toBeDefined()

  await act(async () => pending.resolve(ana))

  expect(screen.getByRole('heading', { name: 'Ana' })).toBeDefined()
})

test('a missing profile is a message, not an error', async () => {
  await renderAsync(<ProfilePanel id={id} load={async () => null} />)

  expect(screen.getByText('This profile does not exist.')).toBeDefined()
  expect(screen.queryByRole('alert')).toBeNull()
})

test('a failed load offers a retry that loads again', async () => {
  const consoleError = spyOn(console, 'error').mockImplementation(() => {})
  const load = async () => {
    load.calls += 1
    if (load.calls === 1) throw new Error('503')
    return ana
  }
  load.calls = 0

  try {
    await renderAsync(<ProfilePanel id={id} load={load} />)
    await clickAsync(screen.getByRole('button', { name: 'Try again' }))

    expect(screen.getByRole('heading', { name: 'Ana' })).toBeDefined()
    expect(load.calls).toBe(2)
  } finally {
    consoleError.mockRestore()
  }
})

test('switching tab keeps the current content instead of the skeleton', async () => {
  await renderAsync(<ProfilePanel id={id} load={async () => ana} />)

  fireEvent.click(screen.getByRole('button', { name: 'Activity' }))

  expect(screen.queryByText('Loading profile…')).toBeNull()
  expect(screen.getByRole('heading', { name: 'Ana' })).toBeDefined()
  await act(async () => {})
  expect(screen.getByText('No activity yet for p1.')).toBeDefined()
})
```

`src/entry/hydration.test.tsx`:

```tsx
import { afterEach, expect, test } from 'bun:test'
import { act } from 'react'
import { hydrateRoot, type Root } from 'react-dom/client'
import { renderToReadableStream } from 'react-dom/server'
import { hydrateApp } from './hydrate'
import { renderApp } from './render-server'

let root: Root | undefined

afterEach(() => {
  act(() => root?.unmount())
  root = undefined
  document.body.innerHTML = ''
})

async function serverHtml(stream: Promise<ReadableStream>): Promise<HTMLElement> {
  const container = document.createElement('div')
  container.innerHTML = await new Response(await stream).text()
  document.body.append(container)
  return container
}

test('the server HTML hydrates with no mismatch', async () => {
  const container = await serverHtml(renderApp())
  const errors: unknown[] = []

  await act(async () => {
    root = hydrateApp(container, (error) => errors.push(error))
  })

  expect(errors).toEqual([])
  expect(container.querySelector('[role="status"]')?.textContent).toBe('Online')
})

test('a render that is not idempotent fails hydration', async () => {
  let renders = 0
  function Stamp() {
    renders += 1
    return <p>render {renders}</p>
  }
  const container = await serverHtml(renderToReadableStream(<Stamp />))
  const errors: unknown[] = []

  await act(async () => {
    root = hydrateRoot(container, <Stamp />, { onRecoverableError: (error) => errors.push(error) })
  })

  expect(errors.length).toBeGreaterThan(0)
})
```

`src/server-components/rename-note.test.ts`:

```ts
import { afterEach, expect, test } from 'bun:test'
import { listNotes, signInAs } from './notes-store'
import { renameNote } from './rename-note'

afterEach(() => signInAs(null))

test('rejects a caller with no session', async () => {
  expect(await renameNote({ noteId: 'n1', title: 'New' })).toEqual({ ok: false, error: 'unauthenticated' })
})

test('rejects input that fails the schema', async () => {
  signInAs('u1')
  expect(await renameNote({ noteId: 'n1', title: '   ' })).toEqual({ ok: false, error: 'invalid' })
})

test("rejects another user's note as not found", async () => {
  signInAs('u1')
  expect(await renameNote({ noteId: 'n2', title: 'Mine now' })).toEqual({ ok: false, error: 'not-found' })
})

test('renames an owned note and returns the view without private fields', async () => {
  signInAs('u1')
  const result = await renameNote({ noteId: 'n1', title: 'Shopping' })

  expect(result).toEqual({ ok: true, note: { id: 'n1', title: 'Shopping', body: 'Milk, eggs' } })
  expect(await listNotes('u1')).toEqual([{ id: 'n1', title: 'Shopping', body: 'Milk, eggs' }])
})
```

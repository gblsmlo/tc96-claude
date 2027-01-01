---
description: The canonical bun test code of the bun-test skill, one example per recurring case (file name and scoped run, bunfig.toml [test], preloads, isolation, time, async, snapshots, a component test, the CI step), each naming the BUN-TEST-* rules it applies.
---

# Bun test examples

The shape of the code the skill writes, checked on Bun 1.5.0, TypeScript 5.9.3,
`@types/bun` 1.3.6, `@happy-dom/global-registrator` 21.0.4,
`@testing-library/react` 16.3.3 and React 19.1.1 with `tsc --noEmit`,
`bun test` and `bun test --randomize`. The CI step was not run locally. Names
(`invoice`, `Counter`) are placeholders; the structure is what write mode
copies and review mode compares against. A project file that differs wins
(step 1 of the skill).

## Contents

1. File name and a scoped run
2. `bunfig.toml [test]`
3. Preloads
4. Isolation: spies and module mocks
5. Time and time zone
6. Async code and assertions in a `catch`
7. Snapshots and a known bug
8. A component test
9. The CI step

## 1. File name and a scoped run

Rules: `BUN-TEST-01`, `BUN-TEST-13`.

The test sits next to its code and ends in `.test.ts`. A run that names a
file starts with `./`; without it the filter matches any path that contains
the text.

```sh
bun test ./src/invoice.test.ts
```

## 2. `bunfig.toml [test]`

Rules: `BUN-TEST-28`, `BUN-TEST-24`, `BUN-TEST-25`.

The order of the files is random on every run. Bun prints the seed of each
run, and `bun test --seed=<n>` repeats its order; a `seed` in this file would
give every run the same one. Coverage is reported with no threshold: a project
that decides on one gates `lines` and `functions`. The DOM preload comes
before the Testing Library one.

```toml
[test]
preload = ["./test/setup.ts", "./test/happydom.ts", "./test/testing-library.ts"]
randomize = true
coverageReporter = ["text", "lcov"]
```

## 3. Preloads

Rules: `BUN-TEST-02`, `BUN-TEST-03`, `BUN-TEST-04`, `BUN-TEST-24`,
`BUN-TEST-25`, `BUN-TEST-26`, `BUN-TEST-34`.

`setup.ts` holds what every file needs: the module mock that stops a
connection to an outside service from opening at import, and the hook that
undoes spies, the frozen clock and fake timers after each test.
`mock.restore()` does not undo the module mock, which stays for the whole
process. So the project's own database is not mocked here: no test could prove
a query any more (`TEST-01`, `TEST-05`).

```ts
import { afterEach, jest, mock, setSystemTime } from 'bun:test'

mock.module('../src/mailer', () => ({
  mailer: { send: async () => {} },
}))

afterEach(() => {
  mock.restore()
  setSystemTime()
  jest.useRealTimers()
})
```

The module the mock replaces throws at load when the environment is missing,
so a mock registered after the import would be too late.

```ts
const url = process.env.SMTP_URL
if (!url) throw new Error('SMTP_URL is not set')
```

The DOM is registered in its own file, and Testing Library, which reads the
globals when it loads, comes in a second one with `cleanup()`.

```ts
import { GlobalRegistrator } from '@happy-dom/global-registrator'

GlobalRegistrator.register()
```

```ts
import { cleanup } from '@testing-library/react'
import { afterEach } from 'bun:test'

afterEach(cleanup)
```

## 4. Isolation: spies and module mocks

Rules: `BUN-TEST-02`, `BUN-TEST-03`, `BUN-TEST-09`, `BUN-TEST-35`.

A spy is created inside the test and restored by the preload hook. It fixes
what comes from outside the code, and the assertion is on the result, not on
the spy. The state a test needs is set up in its own file, not inherited from
another.

```ts
describe('createInvoice', () => {
  test('gives the invoice the generated id', () => {
    const id = '0b3f6c1e-7f0a-4d59-9a53-2f1d8c4e6a70'
    spyOn(crypto, 'randomUUID').mockReturnValue(id)

    expect(createInvoice(50).id).toBe(id)
  })
})
```

## 5. Time and time zone

Rules: `BUN-TEST-34`, `BUN-TEST-21`.

The date is frozen with `setSystemTime` and thawed by the preload. A test of a
formatted date sets `TZ` itself and puts the previous value back.

```ts
describe('isOverdue', () => {
  test('is true after the due date', () => {
    setSystemTime(new Date('2026-03-11T00:00:00.000Z'))

    expect(isOverdue(invoice)).toBe(true)
  })

  test('is false before the due date', () => {
    setSystemTime(new Date('2026-03-09T00:00:00.000Z'))

    expect(isOverdue(invoice)).toBe(false)
  })
})
```

```ts
describe('formatDue', () => {
  test('formats in the zone the test sets', () => {
    const before = process.env.TZ
    process.env.TZ = 'America/Sao_Paulo'

    try {
      expect(formatDue({ ...invoice, dueOn: '2026-03-10T01:00:00.000Z' })).toBe('Mar 9, 2026')
    } finally {
      if (before === undefined) delete process.env.TZ
      else process.env.TZ = before
    }
  })
})
```

## 6. Async code and assertions in a `catch`

Rules: `BUN-TEST-17`, `BUN-TEST-06`, `BUN-TEST-32`.

An async test is an `async` function that awaits the call: no `done`, no
sleep. When the assertion sits in a `catch`, the test declares how many
assertions it runs, so a call that no longer throws fails the test.

```ts
describe('parseTotal', () => {
  test('rejects text that is not a number', () => {
    expect.assertions(1)

    try {
      parseTotal('abc')
    } catch (error) {
      expect((error as Error).message).toBe('invalid total: abc')
    }
  })
})
```

## 7. Snapshots and a known bug

Rules: `BUN-TEST-19`, `BUN-TEST-05`, `BUN-TEST-11`.

The object with a generated id and a date is snapshotted through property
matchers, and `__snapshots__/` is committed. CI runs `bun test --coverage`
and does not update snapshots (`-u`). A known bug is `test.failing`: it turns red when the code
is fixed.

```ts
describe('createInvoice', () => {
  test('matches its snapshot with the generated fields as matchers', () => {
    expect(createInvoice(50)).toMatchSnapshot({
      id: expect.any(String),
      dueOn: expect.any(String),
    })
  })
```

```ts
describe('legacyRound', () => {
  test.failing('rounds half down (known bug)', () => {
    expect(legacyRound(2.5)).toBe(2)
  })
})
```

## 8. A component test

Rules: `BUN-TEST-25`, `BUN-TEST-26`, `BUN-TEST-30`, `BUN-TEST-31`.

The test waits for the heading that only the loaded state shows (`findBy*`
fails at its deadline with the last error), not for the `Loading` text the
first render already has. `cleanup()` comes from the preload.

```tsx
import { expect, test } from 'bun:test'
import { fireEvent, render, screen } from '@testing-library/react'
import { Counter } from './counter'

test('shows the loaded count and adds one on click', async () => {
  render(<Counter load={async () => 4} />)

  expect(await screen.findByRole('heading', { name: 'Count: 4' })).toBeTruthy()

  fireEvent.click(screen.getByRole('button', { name: 'Add' }))

  expect(await screen.findByRole('heading', { name: 'Count: 5' })).toBeTruthy()
})
```

## 9. The CI step

Rules: `BUN-TEST-15`, `BUN-TEST-05`, `BUN-TEST-18`.

Bun comes from a version file, the type check is its own step, and the tests
run with coverage and no snapshot update.

```yaml
      - uses: oven-sh/setup-bun@v2
        with:
          bun-version-file: .bun-version
      - run: bun ci
      - run: bun run typecheck
      - run: bun run test:ci
```

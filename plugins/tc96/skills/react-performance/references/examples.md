---
description: The canonical code of the react-performance skill: one small catalog app measured and fixed in React 19 and its tests, each section naming the REACT-PERF, REACT-BUNDLE and REACT-BP rules it applies.
---

# React performance examples

Checked with `tsc --noEmit`, `bun test`, `vite build` (with and without the
React Compiler) and two benchmark runs, on react 19.3.1, typescript 5.9.3,
vite 8.4.4, @vitejs/plugin-react 6.3.1, babel-plugin-react-compiler 1.0.0,
@tanstack/react-virtual 3.15.4 and bun 1.5.0-canary.1. A project file that
differs wins.

Not shown: `REACT-PERF-05`, `REACT-PERF-19`, `REACT-BP-20`, `REACT-BP-23`.

## Contents

1. The harness: a render-count gate and a results file
2. The catalog: a memoized row and a deferred filter
3. A virtualized table
4. The React Compiler and `'use no memo'`
5. Tabs: Activity, lazy and preload on intent
6. Reports: progressive regions and an action that imports its code
7. The entry: deferred third-party code, subpaths, static import paths
8. Tests

## 1. The harness: a render-count gate and a results file

Rules: `REACT-PERF-11`, `REACT-PERF-12`, `REACT-PERF-13`, `REACT-PERF-14`,
`REACT-PERF-15`, `REACT-PERF-16`, `REACT-PERF-17`.

```sh
bun bench/catalog.bench.tsx bench-results/before.json
bun bench/catalog.bench.tsx bench-results/after.json
bun bench/compare.ts bench-results/before.json bench-results/after.json
```

```text
catalog-1000 | mount: wall -20.9%; renderName 200 → 200
catalog-1000 | select row: wall 45.5%; renderName 2 → 2
```

`bench/harness.ts`:

```ts
import { arch, cpus, platform } from 'node:os'
import { version as reactVersion } from 'react'

export const HARNESS = 'bench-harness v1'

export type Stats = { median: number; p95: number; min: number; max: number }
export type Counts = { median: number; min: number; max: number }

export type BenchResult = {
  case: string
  scenario: string
  kind: 'mount' | 'interaction'
  n: number
  wallMs: Stats
  profilerMs: Stats
  renders: Record<string, Counts>
}

export type BenchConfig = { iterations: number; mountIterations: number; warmup: number; threshold: number }

export type BenchFile = {
  schema: 'bench-result/v1'
  harness: string
  name: string
  environment: Record<string, string | number>
  config: BenchConfig
  results: BenchResult[]
}

export function stats(samples: number[]): Stats {
  const sorted = samples.toSorted((a, b) => a - b)
  const at = (rank: number) => sorted[Math.min(sorted.length - 1, Math.max(0, rank))] ?? Number.NaN
  return {
    median: at(Math.floor((sorted.length - 1) / 2)),
    p95: at(Math.ceil(0.95 * sorted.length) - 1),
    min: at(0),
    max: at(sorted.length - 1),
  }
}

export function counts(samples: number[]): Counts {
  const { median, min, max } = stats(samples)
  return { median, min, max }
}

export async function environment(seed: number, config: BenchConfig) {
  const happyDom = await Bun.file(Bun.resolveSync('happy-dom/package.json', import.meta.dir)).json()
  return {
    date: new Date().toISOString(),
    runtime: `bun ${Bun.version}`,
    dom: `happy-dom ${happyDom.version} (no layout)`,
    react: reactVersion,
    buildMode: process.env.NODE_ENV ?? 'development',
    seed,
    iterations: config.iterations,
    mountIterations: config.mountIterations,
    warmup: config.warmup,
    machine: `${cpus()[0]?.model ?? 'unknown cpu'}, ${platform()} ${arch()}`,
    harness: HARNESS,
  }
}

export function resultKey(result: Pick<BenchResult, 'case' | 'scenario'>) {
  return `${result.case} | ${result.scenario}`
}
```

`bench/catalog.bench.tsx`:

```tsx
import '../happydom'
import { cleanup, fireEvent, render } from '@testing-library/react'
import { Profiler, type ProfilerOnRenderCallback } from 'react'
import { Catalog } from '../src/catalog/catalog'
import { makeProducts, type Product } from '../src/catalog/product'
import { type BenchConfig, type BenchFile, type BenchResult, counts, environment, HARNESS, stats } from './harness'

const SEED = 7
const config: BenchConfig = { iterations: 5, mountIterations: 3, warmup: 1, threshold: 0.1 }
const products = makeProducts(1_000, SEED)

let nameRenders = 0
const renderName = (product: Product) => {
  nameRenders += 1
  return product.name
}

let profilerMs = 0
const onRender: ProfilerOnRenderCallback = (_id, _phase, actualDuration) => {
  profilerMs += actualDuration
}

function mountCatalog() {
  return render(
    <Profiler id="catalog" onRender={onRender}>
      <Catalog products={products} renderName={renderName} />
    </Profiler>,
  )
}

type Sample = { wall: number; profiler: number; renders: number }

function measure(run: () => void): Sample {
  nameRenders = 0
  profilerMs = 0
  const start = performance.now()
  run()
  return { wall: performance.now() - start, profiler: profilerMs, renders: nameRenders }
}

function toResult(scenario: string, kind: BenchResult['kind'], samples: Sample[]): BenchResult {
  return {
    case: 'catalog-1000',
    scenario,
    kind,
    n: samples.length,
    wallMs: stats(samples.map((sample) => sample.wall)),
    profilerMs: stats(samples.map((sample) => sample.profiler)),
    renders: { renderName: counts(samples.map((sample) => sample.renders)) },
  }
}

const mounts: Sample[] = []
for (let index = 0; index < config.mountIterations; index += 1) {
  mounts.push(measure(mountCatalog))
  cleanup()
}

const view = mountCatalog()
const rows = view.getAllByRole('button')
const selects: Sample[] = []
for (let index = 0; index < config.warmup + config.iterations; index += 1) {
  const sample = measure(() => fireEvent.click(rows[index]!))
  if (index >= config.warmup) selects.push(sample)
}
cleanup()

const output = Bun.argv[2]
if (!output) throw new Error('usage: bun bench/catalog.bench.tsx <results.json>')

const file: BenchFile = {
  schema: 'bench-result/v1',
  harness: HARNESS,
  name: 'catalog',
  environment: await environment(SEED, config),
  config,
  results: [toResult('mount', 'mount', mounts), toResult('select row', 'interaction', selects)],
}
await Bun.write(output, `${JSON.stringify(file, null, 2)}\n`)
```

`bench/compare.ts`:

```ts
import { type BenchFile, resultKey } from './harness'

const [beforePath, afterPath] = Bun.argv.slice(2)
if (!beforePath || !afterPath) throw new Error('usage: bun bench/compare.ts <before.json> <after.json>')

const before: BenchFile = await Bun.file(beforePath).json()
const after: BenchFile = await Bun.file(afterPath).json()
if (before.harness !== after.harness) throw new Error(`harness changed: ${before.harness} → ${after.harness}; rerun both`)

const baseline = new Map(before.results.map((result) => [resultKey(result), result]))
const threshold = after.config.threshold
let renderRegression = false

for (const result of after.results) {
  const key = resultKey(result)
  const old = baseline.get(key)
  if (!old) {
    console.log(`${key}: no baseline`)
    continue
  }
  const delta = (result.wallMs.median - old.wallMs.median) / old.wallMs.median
  const wall = Math.abs(delta) < threshold ? 'within noise' : `${(delta * 100).toFixed(1)}%`
  const renders = Object.entries(result.renders).map(([counter, now]) => {
    const was = old.renders[counter]?.median ?? Number.NaN
    if (now.median > was) renderRegression = true
    return `${counter} ${was} → ${now.median}`
  })
  console.log(`${key}: wall ${wall}; ${renders.join(', ')}`)
}

process.exit(renderRegression ? 1 : 0)
```

## 2. The catalog: a memoized row and a deferred filter

Rules: `REACT-PERF-01`, `REACT-PERF-03`, `REACT-PERF-09`, `REACT-PERF-10`,
`REACT-BP-03`, `REACT-BP-19`.

`src/catalog/product.ts`:

```ts
export type Product = { id: string; name: string; price: number }

export function makeProducts(count: number, seed = 1): Product[] {
  let state = seed
  const next = () => (state = (state * 48271) % 2147483647)
  return Array.from({ length: count }, (_, index) => ({
    id: `p${index}`,
    name: `Product ${index} ${next().toString(36)}`,
    price: next() % 10_000,
  }))
}

export function filterProducts(products: readonly Product[], query: string): Product[] {
  const needle = query.trim().toLowerCase()
  if (needle === '') return products.slice()
  return products.filter((product) => product.name.toLowerCase().includes(needle))
}
```

`src/catalog/product-row.tsx`:

```tsx
import { memo, type ReactNode } from 'react'
import type { Product } from './product'

export type RenderName = (product: Product) => ReactNode

type ProductRowProps = {
  product: Product
  selected: boolean
  onSelect: (id: string) => void
  renderName: RenderName
}

export const ProductRow = memo(function ProductRow({
  product,
  selected,
  onSelect,
  renderName,
}: ProductRowProps) {
  return (
    <li aria-selected={selected} data-product={product.id}>
      <button type="button" onClick={() => onSelect(product.id)}>
        {renderName(product)}
      </button>
      <span>{product.price}</span>
    </li>
  )
})
```

`src/catalog/catalog.tsx`:

```tsx
import { useCallback, useDeferredValue, useMemo, useState } from 'react'
import { filterProducts, type Product } from './product'
import { ProductRow, type RenderName } from './product-row'

export const MAX_VISIBLE = 200

const NO_PRODUCTS: Product[] = []
const renderPlainName: RenderName = (product) => product.name

type CatalogProps = {
  products?: Product[]
  renderName?: RenderName
}

export function Catalog({ products = NO_PRODUCTS, renderName = renderPlainName }: CatalogProps) {
  const [query, setQuery] = useState('')
  const deferredQuery = useDeferredValue(query)
  const matches = useMemo(() => filterProducts(products, deferredQuery), [products, deferredQuery])
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const select = useCallback((id: string) => setSelectedId(id), [])

  return (
    <section aria-label="Catalog">
      <input aria-label="Search" value={query} onChange={(event) => setQuery(event.target.value)} />
      <p>
        {matches.length > MAX_VISIBLE
          ? `Showing ${MAX_VISIBLE} of ${matches.length}: refine the search`
          : `${matches.length} products`}
      </p>
      <ul style={{ opacity: query === deferredQuery ? 1 : 0.6 }}>
        {matches.slice(0, MAX_VISIBLE).map((product) => (
          <ProductRow
            key={product.id}
            product={product}
            selected={product.id === selectedId}
            onSelect={select}
            renderName={renderName}
          />
        ))}
      </ul>
    </section>
  )
}
```

## 3. A virtualized table

Rules: `REACT-PERF-09`.

`src/catalog/product-table.tsx`:

```tsx
import { useVirtualizer } from '@tanstack/react-virtual'
import { useRef } from 'react'
import type { Product } from './product'

const ROW_HEIGHT = 32

export function ProductTable({ products }: { products: Product[] }) {
  const scrollRef = useRef<HTMLDivElement>(null)
  const virtualizer = useVirtualizer({
    count: products.length,
    getScrollElement: () => scrollRef.current,
    estimateSize: () => ROW_HEIGHT,
    overscan: 8,
  })

  return (
    <div ref={scrollRef} role="grid" aria-rowcount={products.length} style={{ height: 480, overflow: 'auto' }}>
      <div style={{ height: virtualizer.getTotalSize(), position: 'relative' }}>
        {virtualizer.getVirtualItems().map((item) => {
          const product = products[item.index]
          if (!product) return null
          return (
            <div
              key={product.id}
              role="row"
              aria-rowindex={item.index + 1}
              style={{ position: 'absolute', top: 0, height: ROW_HEIGHT, transform: `translateY(${item.start}px)` }}
            >
              {product.name}
            </div>
          )
        })}
      </div>
    </div>
  )
}
```

## 4. The React Compiler and `'use no memo'`

Rules: `REACT-PERF-02`, `REACT-PERF-08`.

`vite.compiler.config.ts`:

```ts
import babel from '@rolldown/plugin-babel'
import react, { reactCompilerPreset } from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

export default defineConfig({
  plugins: [react(), babel({ presets: [reactCompilerPreset()] })],
  build: { outDir: 'dist-compiler' },
})
```

`src/reports/price-history.tsx`:

```tsx
export class PriceSeries {
  readonly points: number[] = []
  push(price: number) {
    this.points.push(price)
  }
}

export function PriceHistory({ series, version }: { series: PriceSeries; version: number }) {
  // PriceSeries mutates `points` in place, so a compiled cache keyed on `series`
  // keeps showing the old points. Remove once the feed hands over a new array per update.
  'use no memo'
  return (
    <ol aria-label="Price history" data-version={version}>
      {series.points.map((price, index) => (
        <li key={index}>{price}</li>
      ))}
    </ol>
  )
}
```

## 5. Tabs: Activity, lazy and preload on intent

Rules: `REACT-PERF-07`, `REACT-BUNDLE-04`, `REACT-BUNDLE-08`, `REACT-BP-01`.

`src/app.tsx`:

```tsx
import { Activity, lazy, Suspense, useState, useTransition } from 'react'
import { Catalog } from './catalog/catalog'
import type { Product } from './catalog/product'
import { StockBadge, type SubscribeToStock } from './catalog/stock-badge'
import { useMediaQuery } from './catalog/use-media-query'
import { type ReportsApi, type ReportsData, startReportsData } from './reports/reports-data'

const loadReportsPanel = () => import('./reports/reports-panel')
const ReportsPanel = lazy(loadReportsPanel)

type Tab = 'catalog' | 'reports'

type AppProps = {
  products: Product[]
  api: ReportsApi
  subscribeToStock: SubscribeToStock
}

export function App({ products, api, subscribeToStock }: AppProps) {
  const [tab, setTab] = useState<Tab>('catalog')
  const [reportsData, setReportsData] = useState<ReportsData | null>(null)
  const [isPending, startTransition] = useTransition()
  const compact = useMediaQuery('(max-width: 767px)')

  function showCatalog() {
    startTransition(() => setTab('catalog'))
  }

  function showReports() {
    const data = reportsData ?? startReportsData(api)
    startTransition(() => {
      setReportsData(data)
      setTab('reports')
    })
  }

  return (
    <>
      <nav data-layout={compact ? 'compact' : 'wide'}>
        <button type="button" aria-pressed={tab === 'catalog'} onClick={showCatalog}>
          Catalog
        </button>
        <button
          type="button"
          aria-pressed={tab === 'reports'}
          onPointerEnter={loadReportsPanel}
          onFocus={loadReportsPanel}
          onClick={showReports}
        >
          Reports
        </button>
      </nav>
      <main style={{ opacity: isPending ? 0.6 : 1 }}>
        <Activity mode={tab === 'catalog' ? 'visible' : 'hidden'}>
          <StockBadge subscribe={subscribeToStock} />
          <Catalog products={products} />
        </Activity>
        <Suspense fallback={<p>Loading reports…</p>}>
          {tab === 'reports' && reportsData !== null ? <ReportsPanel data={reportsData} /> : null}
        </Suspense>
      </main>
    </>
  )
}
```

`src/catalog/stock-badge.tsx`:

```tsx
import { useEffect, useState } from 'react'

export type SubscribeToStock = (onUpdate: (inStock: number) => void) => () => void

export function StockBadge({ subscribe }: { subscribe: SubscribeToStock }) {
  const [inStock, setInStock] = useState<number | null>(null)
  useEffect(() => subscribe(setInStock), [subscribe])
  return <p>{inStock === null ? 'Stock: connecting' : `Stock: ${inStock}`}</p>
}
```

`src/catalog/use-media-query.ts`:

```ts
import { useCallback, useSyncExternalStore } from 'react'

export function useMediaQuery(query: string): boolean {
  const subscribe = useCallback(
    (onChange: () => void) => {
      const list = window.matchMedia(query)
      list.addEventListener('change', onChange)
      return () => list.removeEventListener('change', onChange)
    },
    [query],
  )
  return useSyncExternalStore(
    subscribe,
    () => window.matchMedia(query).matches,
    () => false,
  )
}
```

## 6. Reports: progressive regions and an action that imports its code

Rules: `REACT-BUNDLE-01`, `REACT-BUNDLE-02`, `REACT-BUNDLE-05`,
`REACT-PERF-06`, `REACT-BP-07`.

`src/reports/reports-data.ts`:

```ts
export type Summary = { orders: number; revenue: number }
export type SalesPoint = { day: string; total: number }
export type ReportsData = { summary: Promise<Summary>; sales: Promise<SalesPoint[]> }

export type ReportsApi = {
  fetchSummary: () => Promise<Summary>
  fetchSales: () => Promise<SalesPoint[]>
}

export function startReportsData(api: ReportsApi): ReportsData {
  return { summary: api.fetchSummary(), sales: api.fetchSales() }
}
```

`src/reports/reports-panel.tsx`:

```tsx
import { Suspense, use, useState, useTransition } from 'react'
import { ErrorBoundary } from 'react-error-boundary'
import type { ReportsData, SalesPoint, Summary } from './reports-data'

function SummaryCard({ summary }: { summary: Promise<Summary> }) {
  const { orders, revenue } = use(summary)
  return (
    <p>
      {orders} orders, {revenue} revenue
    </p>
  )
}

function SalesTable({ sales }: { sales: Promise<SalesPoint[]> }) {
  const points = use(sales)
  return (
    <table aria-label="Sales">
      <tbody>
        {points.map((point) => (
          <tr key={point.day}>
            <td>{point.day}</td>
            <td>{point.total}</td>
          </tr>
        ))}
      </tbody>
    </table>
  )
}

function ExportButton({ data }: { data: ReportsData }) {
  const [isPending, startTransition] = useTransition()
  const [csv, setCsv] = useState<string | null>(null)

  function exportCsv() {
    startTransition(async () => {
      const [{ buildCsv }, summary, sales] = await Promise.all([
        import('./build-csv'),
        data.summary,
        data.sales,
      ])
      startTransition(() => setCsv(buildCsv(summary, sales)))
    })
  }

  return (
    <>
      <button type="button" onClick={exportCsv} disabled={isPending}>
        {isPending ? 'Exporting…' : 'Export CSV'}
      </button>
      {csv === null ? null : <output aria-label="CSV">{csv}</output>}
    </>
  )
}

export default function ReportsPanel({ data }: { data: ReportsData }) {
  return (
    <section aria-label="Reports">
      <ErrorBoundary fallback={<p role="alert">Summary unavailable</p>}>
        <Suspense fallback={<p style={{ height: 24 }}>Loading summary…</p>}>
          <SummaryCard summary={data.summary} />
        </Suspense>
      </ErrorBoundary>
      <ErrorBoundary fallback={<p role="alert">Sales unavailable</p>}>
        <Suspense fallback={<div style={{ height: 320 }}>Loading sales…</div>}>
          <SalesTable sales={data.sales} />
        </Suspense>
      </ErrorBoundary>
      <ExportButton data={data} />
    </section>
  )
}
```

`src/reports/build-csv.ts`:

```ts
import type { SalesPoint, Summary } from './reports-data'

export function buildCsv(summary: Summary, sales: SalesPoint[]): string {
  const header = `orders,${summary.orders}\nrevenue,${summary.revenue}\nday,total`
  return [header, ...sales.map((point) => `${point.day},${point.total}`)].join('\n')
}
```

## 7. The entry: deferred third-party code, subpaths, static import paths

Rules: `REACT-BUNDLE-06`, `REACT-BUNDLE-07`, `REACT-BUNDLE-09`, `REACT-BP-16`.

`src/main.tsx`:

```tsx
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { App } from './app'
import { makeProducts } from './catalog/product'
import type { SubscribeToStock } from './catalog/stock-badge'
import type { ReportsApi } from './reports/reports-data'

const api: ReportsApi = {
  fetchSummary: () => fetch('/api/reports/summary').then((response) => response.json()),
  fetchSales: () => fetch('/api/reports/sales').then((response) => response.json()),
}

const subscribeToStock: SubscribeToStock = (onUpdate) => {
  const source = new EventSource('/api/stock')
  source.onmessage = (event) => onUpdate(Number(event.data))
  return () => source.close()
}

const root = document.getElementById('root')
if (!root) throw new Error('#root is missing from index.html')

createRoot(root).render(
  <StrictMode>
    <App products={makeProducts(5_000)} api={api} subscribeToStock={subscribeToStock} />
  </StrictMode>,
)

function whenIdle(task: () => void) {
  if (typeof requestIdleCallback === 'function') requestIdleCallback(task, { timeout: 5_000 })
  else window.addEventListener('load', () => setTimeout(task, 1), { once: true })
}

whenIdle(async () => {
  const { initAnalytics } = await import('./analytics')
  initAnalytics((event) => navigator.sendBeacon('/api/events', event))
})
```

`src/analytics.ts`:

```ts
import debounce from 'lodash/debounce'

export function initAnalytics(send: (event: string) => void) {
  const trackWheel = debounce(() => send('wheel'), 500)
  window.addEventListener('wheel', trackWheel, { passive: true })
  send('page_view')
}
```

`src/i18n/load-messages.ts`:

```ts
const loaders = {
  en: () => import('./locales/en'),
  pt: () => import('./locales/pt'),
} as const

export type Locale = keyof typeof loaders

export async function loadMessages(locale: Locale) {
  const { messages } = await loaders[locale]()
  return messages
}
```

## 8. Tests

Rules: `REACT-PERF-07`, `REACT-PERF-09`, `REACT-PERF-11`, `REACT-PERF-18`,
`REACT-BUNDLE-02`, `REACT-BUNDLE-07`, `REACT-BP-06`.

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

`test/catalog.test.tsx`:

```tsx
import { afterEach, describe, expect, test } from 'bun:test'
import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react'
import { Catalog, MAX_VISIBLE } from '../src/catalog/catalog'
import { makeProducts, type Product } from '../src/catalog/product'

afterEach(cleanup)

function countedRenderer(format: (product: Product) => string = (product) => product.name) {
  const calls = { count: 0 }
  const renderName = (product: Product) => {
    calls.count += 1
    return format(product)
  }
  return { calls, renderName }
}

const products = makeProducts(50)

describe('Catalog render count', () => {
  test('selecting a row re-renders only the old and the new selection', () => {
    const { calls, renderName } = countedRenderer()
    render(<Catalog products={products} renderName={renderName} />)
    const buttons = screen.getAllByRole('button')

    fireEvent.click(buttons[3]!)
    calls.count = 0
    fireEvent.click(buttons[7]!)

    expect(calls.count).toBe(2)
  })

  test('caps the rendered rows however many products match', () => {
    render(<Catalog products={makeProducts(1_000)} />)
    expect(screen.getAllByRole('listitem')).toHaveLength(MAX_VISIBLE)
    expect(screen.getByText(`Showing ${MAX_VISIBLE} of 1000: refine the search`)).toBeDefined()
  })
})

describe('Catalog memo invalidation paths', () => {
  test('a new renderName re-renders every row', () => {
    const { rerender } = render(<Catalog products={products} />)
    rerender(<Catalog products={products} renderName={(product) => product.name.toUpperCase()} />)
    expect(screen.getByText(products[0]!.name.toUpperCase())).toBeDefined()
  })

  test('the selected flag moves between rows', () => {
    render(<Catalog products={products} />)
    const [first, second] = screen.getAllByRole('listitem')
    fireEvent.click(within(first!).getByRole('button'))
    fireEvent.click(within(second!).getByRole('button'))
    expect(first!.getAttribute('aria-selected')).toBe('false')
    expect(second!.getAttribute('aria-selected')).toBe('true')
  })

  test('a changed product reaches its row', () => {
    const { rerender } = render(<Catalog products={products} />)
    const renamed = products.map((product, index) => (index === 0 ? { ...product, name: 'Renamed' } : product))
    rerender(<Catalog products={renamed} />)
    expect(screen.getByText('Renamed')).toBeDefined()
  })
})

test('the input keeps every keystroke while the list catches up', async () => {
  render(<Catalog products={products} />)
  const input = screen.getByLabelText<HTMLInputElement>('Search')
  fireEvent.change(input, { target: { value: 'Product 13' } })
  expect(input.value).toBe('Product 13')
  await waitFor(() => expect(screen.getAllByRole('listitem')).toHaveLength(1))
})
```

`test/app.test.tsx`:

```tsx
import { afterEach, expect, test } from 'bun:test'
import { act, cleanup, fireEvent, render, screen } from '@testing-library/react'
import { App } from '../src/app'
import { makeProducts } from '../src/catalog/product'
import type { SubscribeToStock } from '../src/catalog/stock-badge'
import type { ReportsApi, SalesPoint } from '../src/reports/reports-data'

afterEach(cleanup)

function stockFeed() {
  const log: string[] = []
  const subscribe: SubscribeToStock = (onUpdate) => {
    log.push('subscribe')
    onUpdate(3)
    return () => log.push('unsubscribe')
  }
  return { log, subscribe }
}

function reportsApi() {
  let resolveSales: (points: SalesPoint[]) => void = () => {}
  const api: ReportsApi = {
    fetchSummary: async () => ({ orders: 12, revenue: 3400 }),
    fetchSales: () => new Promise((resolve) => (resolveSales = resolve)),
  }
  return { api, resolveSales: (points: SalesPoint[]) => resolveSales(points) }
}

// A click that starts a transition runs in async act: with a synchronous act
// the suspended transition never committed under bun and happy-dom.
async function click(name: string) {
  await act(async () => fireEvent.click(screen.getByRole('button', { name })))
}

test('a hidden tab keeps its state and cleans up its Effects', async () => {
  const feed = stockFeed()
  render(<App products={makeProducts(20)} api={reportsApi().api} subscribeToStock={feed.subscribe} />)
  fireEvent.change(screen.getByLabelText('Search'), { target: { value: 'Product 1' } })

  await click('Reports')
  await screen.findByRole('region', { name: 'Reports' })
  expect(feed.log).toEqual(['subscribe', 'unsubscribe'])

  await click('Catalog')
  expect(feed.log).toEqual(['subscribe', 'unsubscribe', 'subscribe'])
  expect(screen.getByLabelText<HTMLInputElement>('Search').value).toBe('Product 1')
})

test('the fast region shows while the slow one is still loading', async () => {
  const { api, resolveSales } = reportsApi()
  render(<App products={makeProducts(20)} api={api} subscribeToStock={stockFeed().subscribe} />)

  await click('Reports')
  await screen.findByRole('region', { name: 'Reports' })
  expect(screen.getByText('12 orders, 3400 revenue')).toBeDefined()
  expect(screen.getByText('Loading sales…')).toBeDefined()

  await act(async () => resolveSales([{ day: '2026-12-01', total: 900 }]))
  expect(screen.getByRole('table', { name: 'Sales' })).toBeDefined()

  await click('Export CSV')
  expect(screen.getByLabelText('CSV').textContent).toContain('2026-12-01,900')
})
```

`test/product-table.test.tsx`:

```tsx
import { afterEach, beforeEach, expect, test } from 'bun:test'
import { cleanup, render, screen } from '@testing-library/react'
import { makeProducts } from '../src/catalog/product'
import { ProductTable } from '../src/catalog/product-table'

const measured = ['clientWidth', 'clientHeight'] as const
const layoutFree = measured.map((key) => Object.getOwnPropertyDescriptor(HTMLElement.prototype, key))

// happy-dom has no layout: every element measures 0 x 0, so the virtualizer
// would show no rows. Elements get the size the scroll container has in CSS.
beforeEach(() => {
  Object.defineProperty(HTMLElement.prototype, 'clientWidth', { configurable: true, get: () => 800 })
  Object.defineProperty(HTMLElement.prototype, 'clientHeight', { configurable: true, get: () => 480 })
})

afterEach(() => {
  measured.forEach((key, index) => {
    const descriptor = layoutFree[index]
    if (descriptor) Object.defineProperty(HTMLElement.prototype, key, descriptor)
    else Reflect.deleteProperty(HTMLElement.prototype, key)
  })
  cleanup()
})

test('ten thousand products mount only the rows in view', () => {
  render(<ProductTable products={makeProducts(10_000)} />)
  const rows = screen.getAllByRole('row')
  expect(screen.getByRole('grid').getAttribute('aria-rowcount')).toBe('10000')
  expect(rows.length).toBeGreaterThan(0)
  expect(rows.length).toBeLessThan(50)
})
```

`test/client-only.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { cache } from 'react'
import { loadMessages } from '../src/i18n/load-messages'

test('cache does not memoize outside Server Components', () => {
  let calls = 0
  const square = cache((value: number) => {
    calls += 1
    return value * value
  })
  square(4)
  square(4)
  expect(calls).toBe(2)
})

test('each locale loads through its static import', async () => {
  expect((await loadMessages('pt')).reports).toBe('Relatórios')
})
```

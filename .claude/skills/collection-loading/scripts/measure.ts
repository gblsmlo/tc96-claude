// Measures a collection route's loading (references/metric.md): time to first feedback and to rows on a navigation
// and on a filter change, empty-page flashes, and React commits (actualDuration from the DevTools hook, the data the
// Profiler records). Runs under Bun and drives the target repository's own Playwright.
//
// WT=<checkout> LABEL=<name> OUT_DIR=<dir> START_PATH=/acme/contratos LINK_NAME=Tarefas \
// ROW_SELECTOR='[data-slot="tasks-row"]' EMPTY_TEXT='Nenhuma tarefa ainda' FILTER_QUERY='?status=completed' \
// RESET_KEYS=status RUNS=7 WARMUP=2 DELAYS=0,1200 bun --env-file=<seed .env> measure.ts
import { mkdirSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'

const required = (name: string) => {
  const value = process.env[name]
  if (!value) throw new Error(`${name} is required`)
  return value
}

const WT = required('WT')
const PLAYWRIGHT_FROM = process.env.PLAYWRIGHT_FROM ?? `${WT}/apps/playwright/package.json`
const { chromium } = createRequire(PLAYWRIGHT_FROM)('@playwright/test') as typeof import('@playwright/test')

const ADMIN = process.env.ADMIN_URL ?? 'http://localhost:3002'
const API = process.env.API_URL ?? 'http://localhost:3001'
const WEB = process.env.WEB_URL ?? 'http://localhost:3000'
const SIGN_IN_PATH = process.env.SIGN_IN_PATH ?? '/api/auth/sign-in/email'
const START_PATH = required('START_PATH')
const LINK_NAME = required('LINK_NAME')
const ROW_SELECTOR = required('ROW_SELECTOR')
const EMPTY_TEXT = process.env.EMPTY_TEXT ?? ''
const SKELETON_SELECTOR = process.env.SKELETON_SELECTOR ?? '[data-slot="data-collection-skeleton"]'
const BUSY_SELECTOR = process.env.BUSY_SELECTOR ?? '[data-slot="data-collection-reloading"][aria-busy="true"]'
const FILTER_QUERY = required('FILTER_QUERY')
const RESET_KEYS = (process.env.RESET_KEYS ?? '').split(',').filter(Boolean)
const SERVER_FN_PATH = process.env.SERVER_FN_PATH ?? '_serverFn'
const RUNS = Number(process.env.RUNS ?? 7)
const WARMUP = Number(process.env.WARMUP ?? 2)
const DELAYS = (process.env.DELAYS ?? '0,1200').split(',').map(Number)
const LABEL = process.env.LABEL ?? 'baseline'
const OUT_DIR = required('OUT_DIR')
const OUT = `${OUT_DIR}/results-${LABEL}.json`

const INIT = `
(() => {
  const ROW = ${JSON.stringify(ROW_SELECTOR)}, SKELETON = ${JSON.stringify(SKELETON_SELECTOR)};
  const BUSY = ${JSON.stringify(BUSY_SELECTOR)}, EMPTY = ${JSON.stringify(EMPTY_TEXT)};
  window.__perf = { commits: [] };
  const hook = {
    renderers: new Map(), supportsFiber: true, isDisabled: false,
    inject(renderer) { const id = this.renderers.size + 1; this.renderers.set(id, renderer); return id },
    onScheduleFiberRoot() {}, onCommitFiberUnmount() {}, onPostCommitFiberRoot() {}, checkDCE() {},
    onCommitFiberRoot(_id, root) {
      const d = root && root.current ? root.current.actualDuration : undefined;
      window.__perf.commits.push({ t: performance.now(), d: typeof d === 'number' ? d : -1 });
    },
  };
  Object.defineProperty(window, '__REACT_DEVTOOLS_GLOBAL_HOOK__', { value: hook, configurable: true });
  const rowKey = () => [...document.querySelectorAll(ROW)].map((r) => r.textContent).join('|');
  const emptyShown = () => EMPTY !== '' && [...document.querySelectorAll('h1,h2,h3,p,div')]
    .some((e) => e.childElementCount === 0 && e.textContent && e.textContent.trim() === EMPTY);
  window.__watch = (kind) => {
    const before = rowKey();
    const s = { kind, t0: performance.now(), feedback: null, rows: null, emptySeen: false, skeletonSeen: false,
      busySeen: false, done: false, timeout: false, commitsFrom: window.__perf.commits.length };
    window.__result = s;
    if (kind === 'nav') document.addEventListener('click', (e) => { s.t0 = e.timeStamp }, { capture: true, once: true });
    const tick = () => {
      const t = performance.now() - s.t0;
      const sk = !!document.querySelector(SKELETON);
      const busy = !!document.querySelector(BUSY);
      const n = document.querySelectorAll(ROW).length;
      const changed = kind === 'nav' ? n > 0 : rowKey() !== before;
      if (sk) s.skeletonSeen = true;
      if (busy) s.busySeen = true;
      if (emptyShown()) s.emptySeen = true;
      const shows = kind === 'nav' ? (sk || n > 0) : (sk || busy || changed);
      if (s.feedback === null && shows && t >= 0) s.feedback = t;
      if (s.rows === null && n > 0 && changed && !sk && !busy) { s.rows = t; s.rowsAt = performance.now() }
      if (s.rows !== null && performance.now() - s.rowsAt > 600) {
        s.commits = window.__perf.commits.slice(s.commitsFrom).filter((c) => c.t >= s.t0 && c.t <= s.rowsAt + 600);
        s.done = true;
        return;
      }
      if (t > 30000) { s.timeout = true; s.done = true; return }
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  };
  // The same call a toolbar filter makes: navigate({ search: (current) => ({ ...current, ...changes }) }).
  window.__filter = (query) => {
    const changes = Object.fromEntries(new URLSearchParams(query));
    window.__watch('filter');
    window.__result.t0 = performance.now();
    window.__TSR_ROUTER__.navigate({ to: '.', search: (current) => ({ ...current, ...changes }) });
  };
})();
`

type Commit = { t: number; d: number }
type Result = {
  kind: string
  feedback: number | null
  rows: number | null
  emptySeen: boolean
  skeletonSeen: boolean
  busySeen: boolean
  timeout: boolean
  commits?: Commit[]
}

async function signIn() {
  const email = required('SEED_USER_ADMIN_EMAIL')
  const password = required('SEED_USER_ADMIN_PASSWORD')
  const response = await fetch(`${API}${SIGN_IN_PATH}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', origin: WEB, 'x-real-ip': '127.0.9.9' },
    body: JSON.stringify({ email, password }),
  })
  if (!response.ok) throw new Error(`sign-in answered ${response.status}`)
  return response.headers.getSetCookie().map((raw) => {
    const pair = raw.split(';')[0]!
    const at = pair.indexOf('=')
    return { name: pair.slice(0, at), value: pair.slice(at + 1), domain: new URL(ADMIN).hostname, path: '/' }
  })
}

const median = (values: number[]) => {
  const sorted = [...values].sort((a, b) => a - b)
  const mid = Math.floor(sorted.length / 2)
  if (sorted.length === 0) return Number.NaN
  return sorted.length % 2 ? sorted[mid]! : (sorted[mid - 1]! + sorted[mid]!) / 2
}
const round = (n: number) => Math.round(n * 10) / 10
const spread = (values: number[]) => ({
  median: round(median(values)),
  min: round(Math.min(...values)),
  max: round(Math.max(...values)),
})

function summarize(results: Result[]) {
  const ok = results.filter((r) => !r.timeout && r.feedback !== null && r.rows !== null)
  const commits = ok.map((r) => r.commits ?? [])
  return {
    runs: results.length,
    timeouts: results.length - ok.length,
    feedbackMs: spread(ok.map((r) => r.feedback!)),
    rowsMs: spread(ok.map((r) => r.rows!)),
    emptyFlashRuns: ok.filter((r) => r.emptySeen).length,
    skeletonRuns: ok.filter((r) => r.skeletonSeen).length,
    busyRuns: ok.filter((r) => r.busySeen).length,
    commits: {
      countMedian: median(commits.map((c) => c.length)),
      totalMsMedian: round(median(commits.map((c) => c.reduce((sum, x) => sum + Math.max(0, x.d), 0)))),
      maxMsMedian: round(median(commits.map((c) => Math.max(0, ...c.map((x) => x.d))))),
      over16msMedian: median(commits.map((c) => c.filter((x) => x.d > 16).length)),
    },
  }
}

type RouterWindow = { __TSR_ROUTER__: { navigate: (options: unknown) => Promise<void> } }
type WatchWindow = { __watch: (kind: string) => void; __filter: (query: string) => void; __result: Result & { done: boolean } }

const cookies = await signIn()
const browser = await chromium.launch({ headless: true })
const report: Record<string, unknown> = {
  label: LABEL,
  startPath: START_PATH,
  link: LINK_NAME,
  filter: FILTER_QUERY,
  runs: RUNS,
  warmup: WARMUP,
  at: new Date().toISOString(),
  conditions: {},
}
const consoleErrors: string[] = []

try {
  for (const delay of DELAYS) {
    const nav: Result[] = []
    const filter: Result[] = []
    for (let run = 0; run < RUNS + WARMUP; run++) {
      const context = await browser.newContext({ viewport: { width: 1440, height: 900 } })
      await context.addCookies(cookies)
      await context.addInitScript({ content: INIT })
      if (delay > 0) {
        await context.route(
          (url) => url.pathname.includes(SERVER_FN_PATH),
          async (route) => {
            await new Promise((resolve) => setTimeout(resolve, delay))
            await route.continue()
          },
        )
      }
      const page = await context.newPage()
      const tag = `[${LABEL} d=${delay} run ${run + 1}]`
      page.on('console', (message) => {
        if (message.type() === 'error') consoleErrors.push(`${tag} ${message.text().slice(0, 300)}`)
      })
      page.on('pageerror', (error) => consoleErrors.push(`${tag} pageerror ${error.message.slice(0, 300)}`))
      try {
        await page.goto(`${ADMIN}${START_PATH}`, { waitUntil: 'load', timeout: 60_000 })
        const link = page.getByRole('link', { name: LINK_NAME, exact: true }).first()
        await link.waitFor({ timeout: 60_000 })
        // A click before hydration is a full page load, not the client navigation being measured.
        await page.waitForFunction(
          (name) => {
            const anchor = [...document.querySelectorAll('a')].find((a) => a.textContent?.trim() === name)
            return anchor ? Object.keys(anchor).some((key) => key.startsWith('__reactProps$')) : false
          },
          LINK_NAME,
          { timeout: 60_000 },
        )
        await page.waitForTimeout(1500 + delay)
        await page.evaluate(() => (window as unknown as WatchWindow).__watch('nav'))
        // No hover first: the router's intent preload would start the reads before the click.
        await link.dispatchEvent('click')
        await page.waitForFunction(() => (window as unknown as WatchWindow).__result.done, undefined, { timeout: 45_000 })
        const navResult = await page.evaluate(() => (window as unknown as WatchWindow).__result)

        await page.waitForTimeout(800 + delay)
        await page.evaluate((query) => (window as unknown as WatchWindow).__filter(query), FILTER_QUERY)
        await page.waitForFunction(() => (window as unknown as WatchWindow).__result.done, undefined, { timeout: 45_000 })
        const filterResult = await page.evaluate(() => (window as unknown as WatchWindow).__result)
        if (RESET_KEYS.length > 0) {
          // The member's last view is saved on the server; clear the filter so the next run opens the same list.
          await page.evaluate(
            (keys) =>
              (window as unknown as RouterWindow).__TSR_ROUTER__.navigate({
                to: '.',
                search: (current: Record<string, unknown>) => ({
                  ...current,
                  ...Object.fromEntries(keys.map((key) => [key, undefined])),
                }),
              }),
            RESET_KEYS,
          )
          await page.waitForTimeout(2000 + delay)
        }
        if (run >= WARMUP) {
          nav.push(navResult)
          filter.push(filterResult)
        }
        const warm = run < WARMUP ? ' (warm-up)' : ''
        console.log(
          `d=${delay} run ${run + 1}/${RUNS + WARMUP}${warm}: nav feedback ${round(navResult.feedback ?? -1)} rows ${round(navResult.rows ?? -1)} | filter feedback ${round(filterResult.feedback ?? -1)} rows ${round(filterResult.rows ?? -1)}`,
        )
      } catch (error) {
        console.log(`d=${delay} run ${run + 1} failed: ${error instanceof Error ? error.message.split('\n')[0] : String(error)}`)
        if (run >= WARMUP) {
          const failed = { kind: 'failed', feedback: null, rows: null, emptySeen: false, skeletonSeen: false, busySeen: false, timeout: true }
          nav.push(failed)
          filter.push(failed)
        }
      } finally {
        await context.close()
      }
    }
    ;(report.conditions as Record<string, unknown>)[`delay_${delay}ms`] = {
      navigation: summarize(nav),
      filterChange: summarize(filter),
      raw: { nav, filter },
    }
  }
} finally {
  await browser.close()
}

report.consoleErrors = consoleErrors
mkdirSync(OUT_DIR, { recursive: true })
writeFileSync(OUT, JSON.stringify(report, null, 2))
for (const [name, value] of Object.entries(report.conditions as Record<string, { navigation: unknown; filterChange: unknown }>)) {
  console.log(`\n== ${LABEL} ${name}`)
  console.log('navigation', JSON.stringify(value.navigation))
  console.log('filterChange', JSON.stringify(value.filterChange))
}
console.log(`\nconsole errors: ${consoleErrors.length}`)
console.log(`written ${OUT}`)

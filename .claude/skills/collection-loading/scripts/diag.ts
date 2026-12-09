// Profiler diagnosis of the filter change (references/validation.md): for every React commit from the navigate call
// to 600 ms after the new rows, which components rendered (PerformedWork, the same test React DevTools uses), their
// self time (selfBaseDuration), the inclusive time of the landmarks, and which props of those landmarks changed.
// Takes measure.ts's variables, plus LANDMARKS=<Name,Name> and ROW_COMPONENT=<the row component's name>.
// WT=<checkout> LABEL=<name> OUT_DIR=<dir> START_PATH=… LINK_NAME=… ROW_SELECTOR=… FILTER_QUERY=… RESET_KEYS=… \
// LANDMARKS=Tasks,ListView,AppShell ROW_COMPONENT=ListRow RUNS=3 WARMUP=1 bun --env-file=<seed .env> diag.ts
import { createRequire } from 'node:module'
import { mkdirSync, writeFileSync } from 'node:fs'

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
const BUSY_SELECTOR = process.env.BUSY_SELECTOR ?? '[data-slot="data-collection-reloading"][aria-busy="true"]'
const FILTER_QUERY = required('FILTER_QUERY')
const RESET_KEYS = (process.env.RESET_KEYS ?? '').split(',').filter(Boolean)
const SERVER_FN_PATH = process.env.SERVER_FN_PATH ?? '_serverFn'
const ROW_COMPONENT = process.env.ROW_COMPONENT ?? 'ListRow'
const RUNS = Number(process.env.RUNS ?? 3)
const WARMUP = Number(process.env.WARMUP ?? 1)
const DELAYS = (process.env.DELAYS ?? '0,1200').split(',').map(Number)
const LABEL = process.env.LABEL ?? 'diag'
const OUT_DIR = required('OUT_DIR')

const LANDMARKS = (
  process.env.LANDMARKS ??
  'MatchInner,Outlet,AppShell,Sidebar,DataCollection,DataCollectionReloading,ListView,ListGroup,CollectionToolbar,CollectionPagination'
).split(',')

const INIT = `
(() => {
  const LANDMARKS = new Set(${JSON.stringify(LANDMARKS)});
  const ROW = ${JSON.stringify(ROW_SELECTOR)}, BUSY = ${JSON.stringify(BUSY_SELECTOR)};
  window.__diag = { on: false, commits: [] };
  const nameOf = (f) => {
    const t = f.type; if (!t) return null;
    if (typeof t === 'function') return t.displayName || t.name || 'Anonymous';
    if (typeof t === 'object') { const inner = t.render || t.type; return t.displayName || (inner && (inner.displayName || inner.name)) || 'Anonymous' }
    return null;
  };
  const COMPONENT_TAGS = new Set([0, 1, 11, 14, 15]);
  const changedProps = (f) => {
    const a = f.alternate; if (!a) return ['<mount>'];
    const p = f.memoizedProps || {}, q = a.memoizedProps || {};
    if (p === q) return [];
    const keys = new Set([...Object.keys(p), ...Object.keys(q)]);
    return [...keys].filter((k) => k !== 'children' ? p[k] !== q[k] : p[k] !== q[k]);
  };
  const walk = (root) => {
    const byName = new Map(); const landmarks = [];
    const stack = [root.current];
    while (stack.length) {
      const f = stack.pop();
      const a = f.alternate;
      const rendered = a === null || (f.flags & 1) === 1;
      if (rendered && COMPONENT_TAGS.has(f.tag)) {
        const n = nameOf(f) || '?';
        const e = byName.get(n) || { n, count: 0, self: 0 };
        e.count++; e.self += f.selfBaseDuration || 0; byName.set(n, e);
        if (LANDMARKS.has(n)) landmarks.push({ n, incl: f.actualDuration, changed: changedProps(f) });
      }
      if (a === null || f.child !== a.child) {
        for (let c = f.child; c; c = c.sibling) stack.push(c);
      }
    }
    return { byName: [...byName.values()].sort((x, y) => y.self - x.self), landmarks };
  };
  const hook = {
    renderers: new Map(), supportsFiber: true, isDisabled: false,
    inject(renderer) { const id = this.renderers.size + 1; this.renderers.set(id, renderer); return id },
    onScheduleFiberRoot() {}, onCommitFiberUnmount() {}, onPostCommitFiberRoot() {}, checkDCE() {},
    onCommitFiberRoot(_id, root) {
      if (!window.__diag.on) return;
      const d = root && root.current ? root.current.actualDuration : -1;
      const w = walk(root);
      const rows = document.querySelectorAll(ROW);
      const busy = !!document.querySelector(BUSY);
      window.__diag.commits.push({ t: performance.now(), d, rows: rows.length, firstRow: rows[0] ? rows[0].textContent.slice(0, 40) : null, busy, url: location.search, ...w });
    },
  };
  Object.defineProperty(window, '__REACT_DEVTOOLS_GLOBAL_HOOK__', { value: hook, configurable: true });
  const rowKey = () => [...document.querySelectorAll(ROW)].map((r) => r.textContent).join('|');
  window.__filter = (query) => {
    const changes = Object.fromEntries(new URLSearchParams(query));
    const before = rowKey();
    const s = { t0: performance.now(), rows: null, done: false };
    window.__result = s;
    window.__diag.commits = []; window.__diag.on = true;
    const tick = () => {
      const busy = !!document.querySelector(BUSY);
      const n = document.querySelectorAll(ROW).length;
      if (s.rows === null && n > 0 && rowKey() !== before && !busy) { s.rows = performance.now() - s.t0; s.rowsAt = performance.now() }
      if (s.rows !== null && performance.now() - s.rowsAt > 600) {
        window.__diag.on = false;
        s.commits = window.__diag.commits.filter((c) => c.t >= s.t0 && c.t <= s.rowsAt + 600).map((c) => ({ ...c, t: c.t - s.t0 }));
        s.done = true; return;
      }
      if (performance.now() - s.t0 > 30000) { s.done = true; s.timeout = true; return }
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
    window.__TSR_ROUTER__.navigate({ to: '.', search: (current) => ({ ...current, ...changes }) });
  };
})();
`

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

type W = { __filter: (q: string) => void; __result: { done: boolean }; __TSR_ROUTER__: { navigate: (o: unknown) => Promise<void> } }
const cookies = await signIn()
const browser = await chromium.launch({ headless: true })
const out: Record<string, unknown[]> = {}
try {
  for (const delay of DELAYS) {
    out[`delay_${delay}ms`] = []
    for (let run = 0; run < RUNS + WARMUP; run++) {
      const context = await browser.newContext({ viewport: { width: 1440, height: 900 } })
      await context.addCookies(cookies)
      await context.addInitScript({ content: INIT })
      if (delay > 0)
        await context.route((u) => u.pathname.includes(SERVER_FN_PATH), async (route) => {
          await new Promise((r) => setTimeout(r, delay))
          await route.continue()
        })
      const page = await context.newPage()
      try {
        await page.goto(`${ADMIN}${START_PATH}`, { waitUntil: 'load', timeout: 60_000 })
        const link = page.getByRole('link', { name: LINK_NAME, exact: true }).first()
        await link.waitFor({ timeout: 60_000 })
        await page.waitForTimeout(1500 + delay)
        await link.dispatchEvent('click')
        await page.waitForSelector(ROW_SELECTOR, { timeout: 45_000 })
        await page.waitForTimeout(800 + delay)
        await page.evaluate((query) => (window as unknown as W).__filter(query), FILTER_QUERY)
        await page.waitForFunction(() => (window as unknown as W).__result.done, undefined, { timeout: 45_000 })
        const result = await page.evaluate(() => (window as unknown as W).__result)
        if (RESET_KEYS.length > 0) {
          await page.evaluate(
            (keys) =>
              (window as unknown as W).__TSR_ROUTER__.navigate({
                to: '.',
                search: (c: Record<string, unknown>) => ({ ...c, ...Object.fromEntries(keys.map((k) => [k, undefined])) }),
              }),
            RESET_KEYS,
          )
          await page.waitForTimeout(2000 + delay)
        }
        if (run >= WARMUP) out[`delay_${delay}ms`]!.push(result)
        console.log(`d=${delay} run ${run + 1}: rows ${JSON.stringify((result as { rows: number }).rows)}`)
      } catch (error) {
        console.log(`d=${delay} run ${run + 1} failed: ${error instanceof Error ? error.message.split('\n')[0] : String(error)}`)
      } finally {
        await context.close()
      }
    }
  }
} finally {
  await browser.close()
}
mkdirSync(OUT_DIR, { recursive: true })
writeFileSync(`${OUT_DIR}/diag-${LABEL}.json`, JSON.stringify(out, null, 2))

type Commit = { t: number; d: number; rows: number; busy: boolean; firstRow: string | null; byName: { n: string; count: number; self: number }[]; landmarks: { n: string; incl: number; changed: string[] }[] }
const r1 = (n: number) => Math.round(n * 10) / 10
for (const [cond, runs] of Object.entries(out)) {
  for (const [i, run] of (runs as { rows: number; commits: Commit[] }[]).entries()) {
    console.log(`\n=== ${LABEL} ${cond} run ${i + 1}: rows at ${r1(run.rows)} ms, ${run.commits.length} commits`)
    for (const c of run.commits) {
      const listRows = c.byName.find((e) => e.n === ROW_COMPONENT)?.count ?? 0
      const total = c.byName.reduce((s, e) => s + e.count, 0)
      console.log(`  t=${r1(c.t)} d=${r1(c.d)} components=${total} ${ROW_COMPONENT}=${listRows} busy=${c.busy} rows=${c.rows}`)
      if (c.d > 5) {
        console.log(`    top self: ${c.byName.slice(0, 10).map((e) => `${e.n}×${e.count}=${r1(e.self)}`).join(', ')}`)
        const marks = new Map<string, { incl: number; changed: string[] }>()
        for (const l of c.landmarks) if (!marks.has(l.n)) marks.set(l.n, l)
        console.log(`    landmarks: ${[...marks.entries()].map(([n, l]) => `${n}=${r1(l.incl)}[${l.changed.join(',')}]`).join(' ')}`)
      }
    }
  }
}

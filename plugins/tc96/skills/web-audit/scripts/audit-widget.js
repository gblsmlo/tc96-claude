// The live indicators of an audit, over any page. Runs three ways: before the page loads
// (navigate_page --initScript), in a loaded page (evaluate_script), or pasted in DevTools.
// Answers window.__tc96Audit; remove() takes everything away.
;(() => {
  if (window.__tc96Audit || window.top !== window.self) return
  const setup = window.__tc96AuditSetup ?? {}
  const startedAt = performance.now()
  const isEarly = document.readyState === 'loading' && !document.body

  // Limits of web.dev; blocking time has only a "good" one there.
  const METRICS = [
    { key: 'lcp', label: 'LCP', name: 'Largest Contentful Paint', good: 2500, poor: 4000 },
    { key: 'inp', label: 'INP', name: 'Interaction to Next Paint', good: 200, poor: 500 },
    { key: 'cls', label: 'CLS', name: 'Cumulative Layout Shift', good: 0.1, poor: 0.25 },
    { key: 'fcp', label: 'FCP', name: 'First Contentful Paint', good: 1800, poor: 3000 },
    { key: 'ttfb', label: 'TTFB', name: 'Time to First Byte', good: 800, poor: 1800 },
    { key: 'blocking', label: 'Blocking', name: 'Blocking time while loading', good: 200, poor: null },
  ]
  const RATING = {
    good: { mark: '✓', word: 'good', color: '#0aac23' },
    improve: { mark: '!', word: 'improve', color: '#fbb315' },
    poor: { mark: '✕', word: 'poor', color: '#dc3c3d' },
    none: { mark: '–', word: 'waiting', color: '#474747' },
  }
  const MAX_ITEMS = 5
  const MAX_ELEMENTS = 3000
  const LOAD_TAIL = 5000
  const OWN_FILE = 'tc96-audit-widget.js'

  const round = (value, digits = 0) => Math.round(value * 10 ** digits) / 10 ** digits
  const cut = (text, size = 120) => (text.length > size ? `${text.slice(0, size - 1)}…` : text)
  // The query and the hash can carry a token or a name.
  const cleanUrl = (url) => {
    try {
      const { origin, pathname, protocol } = new URL(url, location.href)
      if (protocol === 'data:' || protocol === 'blob:') return `${protocol}…`
      return cut(origin === location.origin ? pathname : origin + pathname)
    } catch {
      return ''
    }
  }
  const rate = ({ good, poor }, value) => {
    if (value === null) return 'none'
    if (value <= good) return 'good'
    return poor !== null && value > poor ? 'poor' : 'improve'
  }
  const show = (key, value) => {
    if (value === null) return '—'
    if (key === 'cls') return round(value, 3).toFixed(3)
    return value >= 1000 ? `${round(value / 1000, 2)} s` : `${round(value)} ms`
  }

  // ---------------------------------------------------------------- what an element is

  const reactKey = (element, prefix) => Object.keys(element).find((key) => key.startsWith(prefix))
  const componentOf = (element) => {
    for (let node = element; node; node = node.parentElement) {
      const key = reactKey(node, '__reactFiber$')
      if (!key) continue
      for (let fiber = node[key]; fiber; fiber = fiber.return) {
        const type = fiber.type?.type ?? fiber.type?.render ?? fiber.type
        const name = typeof type === 'function' ? type.displayName || type.name : ''
        // An inline option such as component: () => … is named after its key.
        if (name && name.length > 2 && name !== 'component') return name
      }
      return ''
    }
    return ''
  }
  const describe = (element) => {
    if (!element?.localName) return '(element gone)'
    const steps = []
    for (let node = element; node && steps.length < 4 && !(node === document.body && steps.length > 0); node = node.parentElement) {
      if (node.id && !/[:«\s]/.test(node.id)) {
        steps.unshift(`${node.localName}#${node.id}`)
        break
      }
      const twins = node.parentElement ? [...node.parentElement.children].filter((child) => child.localName === node.localName) : []
      const place = twins.length > 1 ? `:nth-of-type(${twins.indexOf(node) + 1})` : ''
      const first = typeof node.className === 'string' ? node.className.trim().split(/\s+/)[0] : ''
      steps.unshift(node.localName + (first && first.length < 30 ? `.${first}` : '') + place)
    }
    const component = componentOf(element)
    const path = steps.join(' > ')
    return (path.length > 120 ? `…${path.slice(-119)}` : path) + (component ? ` in <${component}>` : '')
  }

  // ---------------------------------------------------------------- metrics

  const [navigation] = performance.getEntriesByType('navigation')
  const origin = navigation?.activationStart ?? 0
  const fromStart = (time) => Math.max(0, time - origin)
  const hiddenAt = () => {
    const hidden = performance.getEntriesByType('visibility-state').find((entry) => entry.name === 'hidden')
    return hidden ? hidden.startTime : Infinity
  }

  // The largest burst of shifts: under 1 s between two, 5 s at most in all.
  const shiftWindow = () => {
    let first = 0
    let last = 0
    let sum = 0
    let worst = 0
    return {
      add(entry) {
        const joins = sum > 0 && entry.startTime - last < 1000 && entry.startTime - first < 5000
        if (!joins) {
          first = entry.startTime
          sum = 0
        }
        last = entry.startTime
        sum += entry.value
        worst = Math.max(worst, sum)
      },
      get value() {
        return worst
      },
    }
  }
  // kind: how the page came to it (push, replace, traverse); empty for the address that was loaded.
  const newRoute = (kind = '') => ({ path: location.pathname, kind, at: performance.now(), shifts: shiftWindow(), worst: 0, longTasks: 0, commits: 0, start: null, interaction: null, first: null, resolved: null, loading: null, matches: [], titleBefore: document.title, title: null, focus: null, scroll: null, settled: false })

  const state = {
    lcp: null, fcp: null, firstInput: Infinity, firstTouch: null, lastInput: -Infinity, shifts: shiftWindow(), biggestShifts: [], longTasks: [],
    interactions: new Map(), own: new Set(), ownTimes: [], ownWork: [], scripts: new Map(), routes: [newRoute()],
    react: { hooked: false, commits: 0, idle: 0, slowest: 0, renderers: null }, router: null, steps: [], paints: new Map(), undo: [], scores: {}, step: '', checks: [], failed: [], stale: false, cost: 0,
  }
  const route = () => state.routes[state.routes.length - 1]
  const routeAt = (time) => state.routes.findLast((row) => row.at <= time) ?? state.routes[0]
  const loadEnd = () => navigation?.loadEventEnd || Infinity

  const observers = []
  const unsupported = []
  const observe = (type, options, each) => {
    if (!PerformanceObserver.supportedEntryTypes.includes(type)) {
      unsupported.push(type)
      return
    }
    const observer = new PerformanceObserver((list) => list.getEntries().forEach(each))
    observer.observe({ type, buffered: true, ...options })
    observers.push(observer)
  }

  observe('paint', {}, (entry) => {
    if (entry.name === 'first-contentful-paint' && entry.startTime < hiddenAt()) state.fcp = fromStart(entry.startTime)
  })
  const isSmallAndHidden = (paint) => !paint.element && !paint.url && paint.size < 336 * 24
  observe('largest-contentful-paint', {}, (entry) => {
    if (entry.startTime >= hiddenAt()) return
    // A closed root hides its element, and so does an element already replaced: only a small one can be the panel's.
    if (host && isSmallAndHidden(entry)) return
    state.stale = true
    state.lcp = { at: entry.startTime, url: entry.url, element: entry.element, where: describe(entry.element) }
  })
  observe('layout-shift', {}, (entry) => {
    if (entry.hadRecentInput) return
    const moved = entry.sources.filter((source) => source.node && source.node !== host)
    if (host && moved.length === 0) return
    state.shifts.add(entry)
    routeAt(entry.startTime).shifts.add(entry)
    const node = moved.map((source) => source.node).find((candidate) => candidate.nodeType === 1) ?? moved[0]?.node.parentElement
    state.biggestShifts.push({ value: entry.value, at: entry.startTime, element: node, where: describe(node) })
    state.biggestShifts.sort((a, b) => b.value - a.value).splice(MAX_ITEMS)
  })

  // A click on the widget is an interaction of the page for the browser.
  const isOwn = (entry) => entry.target === host || state.ownTimes.some((time) => Math.abs(time - entry.startTime) < 1)
  const onEvent = (entry) => {
    const id = entry.interactionId
    if (!id || state.own.has(id)) return
    if (host && isOwn(entry)) {
      state.own.add(id)
      state.interactions.delete(id)
      return
    }
    const end = entry.startTime + entry.duration
    const kept = state.interactions.get(id)
    const next = kept ?? { name: entry.name, start: entry.startTime, begin: entry.processingStart, done: entry.processingEnd, end, where: '', route: routeAt(entry.startTime) }
    next.begin = Math.min(next.begin, entry.processingStart)
    next.done = Math.max(next.done, entry.processingEnd)
    if (end - entry.startTime > next.end - next.start || !next.where) {
      next.name = entry.name
      next.start = entry.startTime
      next.end = end
      if (entry.target) {
        next.element = entry.target
        next.where = describe(entry.target)
      }
    }
    state.interactions.set(id, next)
    next.route.worst = Math.max(next.route.worst, next.end - next.start)
  }
  observe('event', { durationThreshold: 16 }, onEvent)
  observe('first-input', {}, onEvent)

  observe('longtask', {}, (entry) => {
    if (state.ownWork.some(([began, ended]) => began < entry.startTime + entry.duration && ended > entry.startTime)) return
    state.longTasks.push({ at: entry.startTime, duration: entry.duration })
    routeAt(entry.startTime).longTasks += 1
  })
  observe('long-animation-frame', {}, (entry) => {
    for (const script of entry.scripts) {
      if (script.sourceURL.endsWith(OWN_FILE)) continue
      const where = `${script.sourceURL ? cleanUrl(script.sourceURL) : '(inline)'}${script.sourceFunctionName ? ` ${script.sourceFunctionName}()` : ''}`
      const row = state.scripts.get(where) ?? { where, ms: 0, times: 0, layout: 0, invoker: cut(cleanInvoker(script.invoker), 60) }
      row.ms += script.duration
      row.times += 1
      row.layout += script.forcedStyleAndLayoutDuration
      state.scripts.set(where, row)
    }
  })
  const cleanInvoker = (invoker) => (/^https?:/.test(invoker) ? cleanUrl(invoker) : invoker)

  const worstInteraction = () => {
    const slowest = [...state.interactions.values()].sort((a, b) => b.end - b.start - (a.end - a.start))
    if (slowest.length === 0) return null
    const count = Math.max(slowest.length, (performance.interactionCount ?? 0) - state.own.size)
    return slowest[Math.min(slowest.length - 1, Math.floor(count / 50))]
  }
  const blocking = () => {
    if (state.fcp === null || unsupported.includes('longtask')) return null
    const from = state.fcp + origin
    const until = Math.min(loadEnd() + LOAD_TAIL, state.firstInput)
    return state.longTasks
      .filter((task) => task.at + task.duration > from && task.at < until)
      .reduce((sum, task) => sum + Math.max(0, task.duration - 50), 0)
  }
  const values = () => {
    const worst = worstInteraction()
    return {
      lcp: state.lcp ? fromStart(state.lcp.at) : null,
      inp: worst ? worst.end - worst.start : null,
      cls: unsupported.includes('layout-shift') ? null : state.shifts.value,
      fcp: state.fcp,
      ttfb: navigation?.responseStart ? fromStart(navigation.responseStart) : null,
      blocking: blocking(),
    }
  }

  const lcpParts = () => {
    if (!state.lcp || !navigation) return null
    const total = fromStart(state.lcp.at)
    const ttfb = Math.min(total, fromStart(navigation.responseStart))
    const resource = state.lcp.url ? performance.getEntriesByName(state.lcp.url, 'resource')[0] : null
    const requested = resource ? Math.max(ttfb, fromStart(resource.requestStart || resource.startTime)) : ttfb
    const received = resource ? Math.min(total, Math.max(requested, fromStart(resource.responseEnd))) : ttfb
    const parts = [
      { name: 'TTFB', ms: ttfb, target: 40 },
      { name: 'load delay', ms: requested - ttfb, target: 10 },
      { name: 'load time', ms: received - requested, target: 40 },
      { name: 'render delay', ms: total - received, target: 10 },
    ]
    return parts.map((part) => ({ ...part, ms: round(part.ms), share: total ? round((part.ms / total) * 100) : 0 }))
  }
  const inpParts = () => {
    const worst = worstInteraction()
    if (!worst) return null
    return {
      event: worst.name, where: worst.where, route: worst.route.path,
      wait: round(Math.max(0, worst.begin - worst.start)),
      handlers: round(worst.done - worst.begin),
      paint: round(Math.max(0, worst.end - worst.done)),
    }
  }

  // ---------------------------------------------------------------- React

  const hookReact = () => {
    const react = state.react
    react.hooked = true
    const onCommit = (root) => {
      react.commits += 1
      route().commits += 1
      const now = performance.now()
      if (now - state.lastInput > 1000 && now > loadEnd() + LOAD_TAIL) react.idle += 1
      react.slowest = Math.max(react.slowest, root?.current?.actualDuration ?? 0)
    }
    const hook = window.__REACT_DEVTOOLS_GLOBAL_HOOK__ ?? {
      renderers: new Map(), supportsFiber: true, checkDCE() {}, onScheduleFiberRoot() {}, onCommitFiberUnmount() {},
      inject(renderer) {
        this.renderers.set(this.renderers.size + 1, renderer)
        return this.renderers.size
      },
    }
    react.renderers = hook.renderers
    const commit = hook.onCommitFiberRoot
    hook.onCommitFiberRoot = function (_id, root) {
      onCommit(root)
      return commit?.apply(this, arguments)
    }
    window.__REACT_DEVTOOLS_GLOBAL_HOOK__ = hook
  }
  if (isEarly) hookReact()

  const reactOnPage = () => [document, ...document.querySelectorAll('body, body *')].slice(0, 400).some((node) => reactKey(node, '__reactContainer$') || reactKey(node, '__reactFiber$'))
  const reactReport = () => {
    const renderer = [...(state.react.renderers?.values() ?? [])][0]
    if (!renderer && !reactOnPage()) return null
    return {
      version: renderer?.version ?? 'unknown',
      build: renderer ? (renderer.bundleType === 1 ? 'development' : 'production') : 'unknown',
      commits: renderer ? state.react.commits : null,
      idleCommits: renderer ? state.react.idle : null,
      slowestCommit: state.react.slowest ? round(state.react.slowest) : null,
    }
  }

  // ---------------------------------------------------------------- changes of route

  // The interaction that began the change can be long before the address changes, and its content long after.
  observe('soft-navigation', {}, (entry) => {
    const path = new URL(entry.name, location.href).pathname
    const row = state.routes.findLast((candidate) => candidate.kind && candidate.path === path && candidate.interaction === null && candidate.at + 50 > entry.startTime)
    if (!row) return
    row.start = entry.startTime
    row.interaction = entry.interactionId
    row.first = entry.presentationTime || entry.paintTime || entry.startTime + entry.duration
  })
  const MAIN = 'main, [role=main]'
  // The menu marks its new item at once, and that paint can be the largest or the only one.
  const isAroundContent = (element) => {
    if (!element?.isConnected) return false
    if (element.closest('nav, aside, [role=navigation], [role=complementary], [role=banner], [role=tree], [role=menu], [role=menubar]')) return true
    const header = element.closest('header')
    if (header && !header.closest('article') && (element.closest('a, button') || !header.closest(`${MAIN}, section`))) return true
    return document.querySelector(MAIN) !== null && !element.closest(`${MAIN}, dialog, [role=dialog], [role=alertdialog]`)
  }
  // A small mark that pulses, such as a dot of status, is not a page that loads.
  const isLoadingMark = (element) => {
    const box = element.getBoundingClientRect()
    return box.width >= 40 && box.height >= 8 && box.bottom > 0 && box.top < innerHeight && element.checkVisibility({ visibilityProperty: true })
  }
  const loadingMarks = () => [...document.querySelectorAll('[aria-busy=true], [role=progressbar]:not([aria-valuenow]), [data-slot=skeleton], [class*=skeleton i], .animate-pulse')].filter(isLoadingMark)
  const watchLoading = (row, before = new Set(loadingMarks())) => {
    if (row.settled || row !== route() || !window.__tc96Audit) return
    const isLoading = loadingMarks().some((element) => !before.has(element))
    if (isLoading) row.loading = { until: null }
    else if (row.loading?.until === null) row.loading.until = performance.now()
    setTimeout(watchLoading, 100, row, before)
  }

  // The entry of the change itself holds only its first paint, often a menu: the content comes in these.
  observe('interaction-contentful-paint', {}, (entry) => {
    const paint = entry.largestContentfulPaint ?? entry
    if ((host && isSmallAndHidden(paint)) || isAroundContent(paint.element)) return
    const kept = state.paints.get(entry.interactionId)
    if (kept && kept.size >= paint.size) return
    state.paints.set(entry.interactionId, { size: paint.size, at: paint.renderTime || paint.startTime, element: paint.element, where: describe(paint.element) })
  })

  const timed = (own, routeId, step) => function (...args) {
    const row = { route: routeId, step, start: performance.now(), end: null, preload: Boolean(args[0]?.preload) }
    const done = () => {
      row.end = performance.now()
    }
    state.steps.push(row)
    if (state.steps.length > 1000) state.steps.shift()
    try {
      const out = own.apply(this, args)
      if (typeof out?.then === 'function') out.then(done, done)
      else done()
      return out
    } catch (error) {
      done()
      throw error
    }
  }
  const replace = (owner, key, value) => {
    const own = owner[key]
    owner[key] = value
    state.undo.push(() => {
      if (owner[key] === value) owner[key] = own
    })
  }
  // TanStack Router leaves itself in this global, in production too, but no document of it promises so.
  const hookRouter = (router) => {
    if (typeof router?.subscribe !== 'function' || !router.routesById || state.router === router) return
    state.router = router
    state.undo.push(router.subscribe('onResolved', () => {
      route().resolved = performance.now()
    }))
    for (const [id, item] of Object.entries(router.routesById)) {
      const { beforeLoad, loader, component } = item.options
      if (typeof beforeLoad === 'function') replace(item.options, 'beforeLoad', timed(beforeLoad, id, 'beforeLoad'))
      if (typeof loader === 'function') replace(item.options, 'loader', timed(loader, id, 'loader'))
      else if (typeof loader?.handler === 'function') replace(item.options, 'loader', { ...loader, handler: timed(loader.handler, id, 'loader') })
      if (typeof item.lazyFn === 'function') replace(item, 'lazyFn', timed(item.lazyFn, id, 'code'))
      if (typeof component?.preload === 'function') replace(component, 'preload', timed(component.preload, id, 'code'))
    }
  }
  const safeHookRouter = (router) => {
    try {
      hookRouter(router)
    } catch (error) {
      state.routerError = `the router could not be read: ${error.message}`
    }
  }
  const ROUTER = '__TSR_ROUTER__'
  if (window[ROUTER]) safeHookRouter(window[ROUTER])
  else if (isEarly) {
    let router
    Object.defineProperty(window, ROUTER, {
      configurable: true, enumerable: true, get: () => router,
      set(value) {
        router = value
        // It is given in the constructor, before the routes are built.
        queueMicrotask(() => safeHookRouter(value))
      },
    })
    state.undo.push(() => Object.defineProperty(window, ROUTER, { configurable: true, enumerable: true, writable: true, value: router }))
  }

  const resourcesBetween = (from, until) => performance.getEntriesByType('resource').filter((entry) => entry.startTime >= from && entry.startTime < until)
  const isScript = (entry) => /\.m?js$/.test(new URL(entry.name).pathname)
  const isData = (entry) => entry.initiatorType === 'fetch' || entry.initiatorType === 'xmlhttprequest'
  // The longest line of requests where each begins just after another ends: a sign that they wait for each other.
  const inARow = (entries) => {
    const sorted = entries.toSorted((a, b) => a.startTime - b.startTime)
    const lines = sorted.map(() => 1)
    sorted.forEach((entry, i) => {
      for (let j = 0; j < i; j += 1) {
        const gap = entry.startTime - sorted[j].responseEnd
        if (gap >= 0 && gap < 100) lines[i] = Math.max(lines[i], lines[j] + 1)
      }
    })
    return Math.max(0, ...lines)
  }
  const changeOf = (row) => {
    if (!row.kind) return null
    const start = row.start ?? row.at
    const next = state.routes[state.routes.indexOf(row) + 1]
    const until = next ? next.start ?? next.at : Infinity
    const after = (time) => (time === null || time === undefined ? null : round(Math.max(0, time - start)))
    const largest = row.interaction === null ? null : state.paints.get(row.interaction)
    // Chrome can lose the click behind a late paint; what is left is the menu, drawn while the router still worked.
    const content = largest && row.resolved !== null && largest.at < row.resolved - 5 ? null : largest
    const steps = state.steps.filter((step) => !step.preload && step.start >= start - 5 && step.start < until && (step.end === null || step.end - step.start >= 1))
    const early = state.steps.filter((step) => step.start < start && step.start > start - 30000 && (step.preload || step.step === 'code') && row.matches.includes(step.route))
    const resources = resourcesBetween(start, until)
    const data = resources.filter(isData)
    const code = resources.filter(isScript)
    return {
      kind: row.kind,
      content: after(content?.at), contentWhere: content?.where ?? '', first: after(row.first), resolved: after(row.resolved),
      loading: row.loading && { until: after(row.loading.until) },
      steps: steps.map((step) => ({ route: step.route, step: step.step, from: after(step.start), to: after(step.end) })),
      preloaded: [...new Set(early.map((step) => `${step.route} ${step.step}`))],
      codeFiles: code.length, codeKb: round(code.reduce((sum, entry) => sum + entry.decodedBodySize, 0) / 1024),
      requests: data.length, inARow: inARow(data),
      title: row.title, focus: row.focus, scroll: row.scroll,
    }
  }

  // After the change is quiet: no new content and no file for a second.
  const settle = (row) => {
    if (row.settled || !window.__tc96Audit) return
    const now = performance.now()
    const latest = Math.max(row.at, state.paints.get(row.interaction)?.at ?? 0, row.loading?.until ?? 0, ...resourcesBetween(row.at, Infinity).map((entry) => entry.responseEnd))
    const isLast = row === route()
    if (isLast && now - row.at < 15000 && (state.router?.state.isLoading || row.loading?.until === null || now - latest < 1000)) {
      setTimeout(settle, 250, row)
      return
    }
    row.settled = true
    if (!isLast) return
    const focused = document.activeElement
    row.matches = state.router?.state.matches.map((match) => match.routeId) ?? []
    row.title = document.title === row.titleBefore ? 'same' : 'new'
    row.focus = !focused || focused === document.body || focused === document.documentElement ? 'body' : describe(focused)
    row.scroll = round(scrollY)
    runChecks()
  }

  const routerReport = () => {
    const router = state.router
    if (!router) {
      const version = window.__reactRouterVersion
      return version ? { name: 'React Router', version: String(version), preload: null, list: null } : null
    }
    const { options } = router
    const list = Object.values(router.routesById).filter((item) => item.id !== '__root__').map((item) => ({
      id: item.id, path: item.fullPath, page: !item.children?.length || item.fullPath.endsWith('/'),
      split: Boolean(item.lazyFn || item.options.component?.preload), loader: Boolean(item.options.loader), guard: Boolean(item.options.beforeLoad),
      error: Boolean(item.options.errorComponent), pending: Boolean(item.options.pendingComponent), search: Boolean(item.options.validateSearch),
    }))
    return { name: 'TanStack Router', version: '', preload: options.defaultPreload || 'off', list }
  }

  const routeChecks = (add) => {
    const settled = state.routes.filter((row) => row.kind && row.settled && row.title)
    const same = settled.filter((row) => row.title === 'same')
    if (same.length > 0) add('route-title', 'look', 'the page title stays the same after a change of route', 'A11Y-15', same.map((row) => ({ where: row.path })))
    const lost = settled.filter((row) => row.focus === 'body')
    if (lost.length > 0) add('route-focus', 'look', 'the focus falls to the page after a change of route', 'A11Y-15', lost.map((row) => ({ where: row.path })))
  }
  const routerChecks = (add) => {
    const router = state.router
    if (!router) return
    const { options } = router
    const { list } = routerReport()
    const slowGuards = new Map()
    for (const step of state.steps) if (step.step === 'beforeLoad' && step.end - step.start > 100) slowGuards.set(step.route, Math.max(slowGuards.get(step.route) ?? 0, round(step.end - step.start)))
    if (slowGuards.size > 0) add('router-guard', 'look', 'beforeLoad holds the data of the route', 'TSR-LOAD-05', [...slowGuards].map(([where, ms]) => ({ where, note: `${ms} ms` })))
    const withPage = list.filter((item) => item.page)
    const whole = withPage.filter((item) => !item.split)
    if (withPage.length >= 5 && whole.length > 0) add('router-split', whole.length === withPage.length ? 'fail' : 'look', `${whole.length} of ${withPage.length} routes come in the main script`, 'TSR-SPLIT', whole.map((item) => ({ where: item.id })))
    if (!options.defaultPreload) add('router-preload', 'look', 'links do not preload their route', 'TSR-NAV', [{ where: 'defaultPreload is off' }])
    if (options.defaultPreload && options.context?.queryClient && options.defaultPreloadStaleTime !== 0) add('router-preload-stale', 'look', 'the router keeps preloaded data that Query should judge', 'TSR-LOAD-14', [{ where: 'defaultPreloadStaleTime is not 0' }])
    const silent = list.filter((item) => item.loader && !item.error && !item.split)
    if (!options.defaultErrorComponent && silent.length > 0) add('router-error', 'look', 'a loader has no error screen of its own', 'TSR-LOAD-09', silent.map((item) => ({ where: item.id })))
    if (options.defaultPendingMs < 1000 && options.defaultPendingMinMs === 0) add('router-pending', 'look', 'the pending screen can flash', 'TSR-LOAD-08', [{ where: `defaultPendingMs ${options.defaultPendingMs}, defaultPendingMinMs 0` }])
  }

  // ---------------------------------------------------------------- checks

  const isVisible = (element) => element.checkVisibility({ visibilityProperty: true }) && element.getClientRects().length > 0
  const INTERACTIVE = 'a[href], button, input:not([type=hidden]), select, textarea, summary, [role=button], [role=link], [role=checkbox], [role=radio], [role=switch], [role=tab], [role=menuitem], [role=option], [role=combobox], [role=textbox], [role=slider]'
  const FIELDS = 'input:not([type=hidden], [type=button], [type=submit], [type=reset], [type=image]), select, textarea'

  const textOf = (element) => {
    let text = ''
    for (const node of element.childNodes) {
      if (node.nodeType === 3) text += node.data
      if (node.nodeType !== 1 || node.getAttribute('aria-hidden') === 'true') continue
      if (/^(style|script|template)$/.test(node.localName)) continue
      if (node.localName !== 'title' && getComputedStyle(node).display === 'none') continue
      text += ` ${node.getAttribute('aria-label') || node.getAttribute('alt') || textOf(node)}`
    }
    return text.trim()
  }
  const labelOf = (element) => {
    const ids = (element.getAttribute('aria-labelledby') ?? '').split(/\s+/).filter(Boolean)
    const referenced = ids.map((id) => document.getElementById(id)).filter(Boolean).map(textOf).join(' ').trim()
    return referenced || element.getAttribute('aria-label')?.trim() || [...(element.labels ?? [])].map(textOf).join(' ').trim() || element.title.trim()
  }
  const nameOf = (element) => {
    if (element.localName === 'input' && /^(submit|reset)$/.test(element.type)) return element.value || element.type
    if (element.localName === 'input' && element.type === 'button') return element.value || labelOf(element)
    return labelOf(element) || element.getAttribute('alt')?.trim() || textOf(element)
  }

  const pixel = document.createElement('canvas').getContext('2d', { willReadFrequently: true })
  const colors = new Map()
  const rgba = (color) => {
    if (!colors.has(color)) {
      pixel.clearRect(0, 0, 1, 1)
      pixel.fillStyle = color
      pixel.fillRect(0, 0, 1, 1)
      const [r, g, b, a] = pixel.getImageData(0, 0, 1, 1).data
      colors.set(color, [r, g, b, a / 255])
    }
    return colors.get(color)
  }
  const over = (top, bottom) => [0, 1, 2].map((i) => top[i] * top[3] + bottom[i] * (1 - top[3])).concat(1)
  const luminance = (color) => {
    const [r, g, b] = color.map((part) => (part / 255 <= 0.04045 ? part / 255 / 12.92 : ((part / 255 + 0.055) / 1.055) ** 2.4))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b
  }
  // null: an image, a gradient or a transparency decides, so a person has to look.
  const backgroundOf = (element) => {
    const layers = []
    for (let node = element; node; node = node.parentElement) {
      const style = getComputedStyle(node)
      if (style.backgroundImage !== 'none' || style.opacity !== '1' || style.mixBlendMode !== 'normal') return null
      const color = rgba(style.backgroundColor)
      if (color[3] > 0) layers.push(color)
      if (color[3] === 1) break
    }
    return layers.reverse().reduce((below, layer) => over(layer, below), [255, 255, 255, 1])
  }
  const contrast = (elements) => {
    const low = []
    let unsure = 0
    for (const element of elements) {
      if (![...element.childNodes].some((node) => node.nodeType === 3 && node.data.trim())) continue
      if (!isVisible(element) || element.closest(':disabled, [aria-disabled=true]')) continue
      const box = element.getBoundingClientRect()
      const ink = rgba(getComputedStyle(element).color)
      if (ink[3] === 0 || box.right + scrollX <= 0 || box.bottom + scrollY <= 0) continue
      const below = backgroundOf(element)
      if (!below) {
        unsure += 1
        continue
      }
      const style = getComputedStyle(element)
      const [light, dark] = [luminance(over(ink, below)), luminance(below)].sort((a, b) => b - a)
      const ratio = (light + 0.05) / (dark + 0.05)
      const size = parseFloat(style.fontSize)
      const target = size >= 24 || (size >= 18.66 && Number(style.fontWeight) >= 700) ? 3 : 4.5
      if (ratio < target) low.push({ element, note: `${Math.floor(ratio * 100) / 100}:1, needs ${target}:1` })
    }
    return { low, unsure }
  }

  const smallTargets = (controls) => {
    const boxes = controls
      .filter((element) => !(element.localName === 'a' && getComputedStyle(element).display === 'inline'))
      .map((element) => ({ element, box: element.getBoundingClientRect() }))
    const isSmall = ({ box }) => box.width < 24 || box.height < 24
    const middle = ({ box }) => [box.left + box.width / 2, box.top + box.height / 2]
    return boxes.filter(isSmall).filter((small) => {
      const [x, y] = middle(small)
      return boxes.some((other) => {
        if (other === small || other.element.contains(small.element) || small.element.contains(other.element)) return false
        if (isSmall(other)) return Math.hypot(x - middle(other)[0], y - middle(other)[1]) < 24
        return Math.hypot(Math.max(other.box.left - x, 0, x - other.box.right), Math.max(other.box.top - y, 0, y - other.box.bottom)) < 12
      })
    }).map(({ element, box }) => ({ element, note: `${round(box.width)}×${round(box.height)} px` }))
  }

  const accessibilityChecks = (add) => {
    const root = document.documentElement
    const all = [...document.querySelectorAll('body *')].filter((element) => element !== host).slice(0, MAX_ELEMENTS)
    const shown = (selector) => [...document.querySelectorAll(selector)].filter((element) => element !== host && isVisible(element))
    const controls = shown(INTERACTIVE)
    const page = (id, bad, what, rule) => bad && add(id, 'fail', what, rule, [{}])

    page('page-lang', !root.lang.trim(), 'the page has no lang', 'A11Y-15')
    page('page-title', !document.title.trim(), 'the page has no title', 'A11Y-15')
    const mains = shown('main, [role=main]').length
    page('page-main', mains !== 1, `the page has ${mains} main landmarks, needs 1`, 'A11Y-15')
    const headings = shown('h1, h2, h3, h4, h5, h6')
    const tops = headings.filter((heading) => heading.localName === 'h1').length
    page('page-h1', tops !== 1, `the page has ${tops} h1, needs 1`, 'A11Y-15')
    add('heading-skip', 'look', 'a heading skips a level', 'A11Y-15',
      headings.filter((heading, i) => i > 0 && heading.localName[1] - headings[i - 1].localName[1] > 1).map((element) => ({ element })))
    const viewport = document.querySelector('meta[name=viewport]')?.content ?? ''
    page('zoom-blocked', /user-scalable\s*=\s*(no|0)/.test(viewport) || Number(viewport.match(/maximum-scale\s*=\s*([\d.]+)/)?.[1] ?? 5) < 2, 'the page blocks zoom', 'WCAG 1.4.4')
    page('side-scroll', root.scrollWidth > innerWidth + 1, `the page scrolls to the side at ${innerWidth} px`, 'A11Y-14')

    add('img-alt', 'fail', 'an image has no alt', 'A11Y-03',
      shown('img:not([alt]), [role=img]').filter((element) => !labelOf(element) && !element.closest('[aria-hidden=true]') && !textOf(element)).map((element) => ({ element })))
    add('iframe-title', 'fail', 'an iframe has no title', 'A11Y-03', shown('iframe:not([title])').map((element) => ({ element })))
    add('control-name', 'fail', 'a control has no name', 'A11Y-03',
      controls.filter((element) => !element.matches(FIELDS) && !nameOf(element)).map((element) => ({ element })))
    add('field-label', 'fail', 'a field has no label', 'A11Y-06',
      shown(FIELDS).filter((element) => !labelOf(element)).map((element) => ({ element, note: element.placeholder ? 'only a placeholder' : '' })))
    add('tab-order', 'fail', 'a positive tabindex changes the order of Tab', 'A11Y-02',
      shown('[tabindex]').filter((element) => element.tabIndex > 0).map((element) => ({ element })))
    add('hidden-focus', 'fail', 'Tab reaches something hidden from a screen reader', 'A11Y-02',
      shown('[aria-hidden=true] :is(a[href], button, input, select, textarea, [tabindex])').filter((element) => element.tabIndex >= 0 && !element.disabled && !element.closest('[inert]')).map((element) => ({ element })))
    add('small-target', 'fail', 'a target is under 24 px and close to another', 'A11Y-12', smallTargets(controls))

    const rendered = all.find((element) => reactKey(element, '__reactProps$'))
    if (rendered) {
      const propsKey = reactKey(rendered, '__reactProps$')
      add('click-no-key', 'look', 'a click with no keyboard way', 'A11Y-01',
        all.filter((element) => element[propsKey]?.onClick && !element[propsKey].onKeyDown && !element.matches(`${INTERACTIVE}, label`) && element.tabIndex < 0 && !element.querySelector(INTERACTIVE) && isVisible(element)).map((element) => ({ element })))
    }
    const { low, unsure } = contrast(all)
    add('contrast', 'fail', 'text has low contrast', 'A11Y-04', low)
    if (unsure > 0) add('contrast-unsure', 'look', 'text over an image, a gradient or a transparency: look at it', 'A11Y-04', [{ element: null, note: `texts: ${unsure}` }])
    add('captions', 'look', 'a video has no captions track', 'WCAG 1.2.2', shown('video').filter((element) => !element.querySelector('track[kind=captions]')).map((element) => ({ element })))
    add('endless-motion', 'look', 'an animation never ends', 'A11Y-07',
      document.getAnimations().filter((animation) => animation.effect?.getComputedTiming().iterations === Infinity && animation.effect.target).map((animation) => ({ element: animation.effect.target, note: animation.animationName ?? '' })))
  }

  const LAYOUT = ['width', 'height', 'top', 'left', 'right', 'bottom', 'marginTop', 'marginLeft', 'marginRight', 'marginBottom', 'paddingTop', 'paddingLeft']
  const isLocal = /^(localhost|127\.0\.0\.1|\[::1\])$/.test(location.hostname)

  const performanceChecks = (add) => {
    const slow = rate(METRICS[0], values().lcp) !== 'good' && state.lcp
    const element = state.lcp?.element
    if (element?.localName === 'img' && element.loading === 'lazy') add('lcp-lazy', 'fail', 'the LCP image is lazy', 'LCP', [{ element }])
    if (slow && element?.localName === 'img' && element.fetchPriority !== 'high') add('lcp-priority', 'look', 'the LCP image has no fetchpriority="high"', 'LCP', [{ element }])
    if (slow) {
      const off = lcpParts().map((part) => ({ ...part, extra: part.share - part.target })).sort((a, b) => b.extra - a.extra)[0]
      add('lcp-part', 'look', `${off.name} takes ${off.share}% of the LCP, the guide is ${off.target}%`, 'LCP', [{ element, note: `${off.ms} ms` }])
    }
    const resources = performance.getEntriesByType('resource')
    add('render-blocking', 'look', 'a file holds the first paint', 'FCP',
      resources.filter((entry) => entry.renderBlockingStatus === 'blocking').sort((a, b) => b.responseEnd - a.responseEnd).map((entry) => ({ where: cleanUrl(entry.name), note: `until ${round(fromStart(entry.responseEnd))} ms` })))
    if (navigation?.redirectEnd > 0) add('redirect', 'look', 'the address redirects first', 'TTFB', [{ where: location.pathname, note: `${round(navigation.redirectEnd - navigation.redirectStart)} ms` }])
    if (!isLocal) {
      add('not-compressed', 'fail', 'a text file comes with no compression', 'LCP',
        [navigation, ...resources].filter((entry) => entry && /navigation|script|css|link|fetch/.test(entry.initiatorType) && !/\.(woff2?|png|jpe?g|webp|avif|gif)$/.test(new URL(entry.name).pathname) && entry.encodedBodySize > 4096 && entry.encodedBodySize === entry.decodedBodySize)
          .map((entry) => ({ where: cleanUrl(entry.name), note: `${round(entry.encodedBodySize / 1024)} kB` })))
    }

    const images = [...document.images].filter((image) => image.complete && image.naturalWidth > 0 && isVisible(image))
    const isVector = (image) => /\.svg($|\?)|^data:image\/svg/.test(image.currentSrc)
    add('img-size', 'look', 'an image reserves no space', 'CLS',
      images.filter((image) => !(image.getAttribute('width') && image.getAttribute('height')) && getComputedStyle(image).aspectRatio === 'auto' && !/absolute|fixed/.test(getComputedStyle(image).position)).map((image) => ({ element: image })))
    add('img-heavy', 'look', 'an image is far larger than its place', 'LCP',
      images.filter((image) => !isVector(image)).map((image) => {
        const used = image.clientWidth * image.clientHeight * devicePixelRatio ** 2
        return { element: image, times: used ? (image.naturalWidth * image.naturalHeight) / used : 0 }
      }).filter(({ times }) => times > 4).map(({ element: image, times }) => ({ element: image, note: `${round(times)}× the pixels shown` })))
    add('img-below', 'look', 'an image far below loads at once', 'LCP',
      images.filter((image) => image.loading !== 'lazy' && image.getBoundingClientRect().top + scrollY > innerHeight * 2).map((image) => ({ element: image })))
    add('font-display', 'look', 'a font can hide the text while it loads', 'LCP',
      [...document.fonts].filter((font) => font.status === 'loaded' && /auto|block/.test(font.display)).map((font) => ({ where: `${font.family} ${font.weight}`, note: `font-display: ${font.display}` })))
    add('layout-animation', 'look', 'an animation moves the layout: use transform', 'CLS',
      document.getAnimations().flatMap((animation) => {
        const moved = (animation.effect?.getKeyframes?.() ?? []).flatMap(Object.keys).find((key) => LAYOUT.includes(key))
        return moved && animation.effect.target ? [{ element: animation.effect.target, note: moved }] : []
      }))

    const nodes = document.getElementsByTagName('*').length
    if (nodes > 800) {
      let widest = document.body
      for (const candidate of document.querySelectorAll('body *')) if (candidate.childElementCount > widest.childElementCount) widest = candidate
      add('dom-size', nodes > 1400 ? 'fail' : 'look', `the page has ${nodes} elements`, 'INP', [{ element: widest, note: `${widest.childElementCount} children here` }])
    }
  }

  const reactChecks = (add) => {
    const react = reactReport()
    if (!react) return
    if (react.build === 'development') add('react-development', isLocal ? 'look' : 'fail', 'React runs its development build: times are not what a person gets', 'REACT', [{ where: `react ${react.version}` }])
    if (react.idleCommits > 2) add('react-idle', 'look', 'React changes the page while nobody touches it', 'REACT', [{ where: `${react.idleCommits} commits` }])
    if (react.commits === null) add('react-late', 'look', 'the widget came after React: load the page with it to count commits', 'REACT', [{ where: 'commits not counted' }])
  }

  const runChecks = () => {
    const began = performance.now()
    const found = []
    const collect = (area) => (id, level, what, topic, items) => {
      if (items.length > 0) found.push({ id, area, level, what, topic, count: items.length, items: items.slice(0, MAX_ITEMS).map((item) => ({ element: item.element, where: item.where ?? (item.element ? describe(item.element) : ''), note: item.note ?? '' })) })
    }
    const failed = []
    for (const [area, run] of [['performance', performanceChecks], ['react', reactChecks], ['router', routerChecks], ['accessibility', accessibilityChecks], ['accessibility', routeChecks]]) {
      try {
        run(collect(area))
      } catch (error) {
        failed.push(`${area} checks stopped: ${error.message}`)
      }
    }
    state.checks = found.sort((a, b) => (a.level === b.level ? 0 : a.level === 'fail' ? -1 : 1))
    state.failed = failed
    state.stale = false
    state.ownWork.push([began, performance.now()])
    state.cost += performance.now() - began
    return state.checks
  }

  // ---------------------------------------------------------------- report

  const weight = () => {
    const resources = performance.getEntriesByType('resource')
    const scripts = resources.filter((entry) => entry.initiatorType === 'script' || isScript(entry))
    const kb = (entries, field) => round(entries.reduce((sum, entry) => sum + entry[field], 0) / 1024)
    const hosts = new Map()
    for (const entry of resources) {
      const { host: name } = new URL(entry.name)
      if (name && name !== location.host) hosts.set(name, (hosts.get(name) ?? 0) + 1)
    }
    return {
      requests: resources.length,
      transferKb: kb(resources, 'transferSize'),
      scripts: scripts.length,
      scriptKb: kb(scripts, 'decodedBodySize'),
      noSize: resources.filter((entry) => entry.decodedBodySize === 0 && entry.transferSize === 0).length,
      otherHosts: [...hosts].sort((a, b) => b[1] - a[1]).slice(0, 10).map(([name, count]) => `${name} (${count})`),
      elements: document.getElementsByTagName('*').length,
    }
  }
  const limits = () => {
    const notes = [...state.failed]
    if (hiddenAt() < (state.lcp?.at ?? Infinity) && state.fcp === null) notes.push('the page loaded in a hidden tab: LCP and FCP do not count')
    if (!state.lcp && !unsupported.includes('largest-contentful-paint')) notes.push(state.firstTouch ? `no LCP: a ${state.firstTouch.type} on ${state.firstTouch.where} at ${round(state.firstTouch.at)} ms ended its record` : 'no LCP: the browser recorded none for this load')
    if (state.interactions.size === 0) notes.push('no interaction yet: INP needs a real click, tap or key')
    if (document.querySelector('iframe')) notes.push('iframes on the page are not measured')
    if (!isEarly) notes.push('the widget came after the load: interactions under 104 ms before it are not here')
    if (document.querySelectorAll('body *').length > MAX_ELEMENTS) notes.push(`contrast read on the first ${MAX_ELEMENTS} elements`)
    if (state.routerError) notes.push(state.routerError)
    if (state.routes.some((row) => row.kind && row.settled && !changeOf(row).content)) notes.push('a change of route has no time to content: no click or key began it, or the browser saw only the menu change')
    if (unsupported.length > 0) notes.push(`this browser does not report: ${unsupported.join(', ')}`)
    return notes
  }
  const slowScripts = () => [...state.scripts.values()].sort((a, b) => b.ms - a.ms).slice(0, 8).map((row) => ({ ...row, ms: round(row.ms), layout: round(row.layout) }))
  const routeRows = () => state.routes.slice(-60).map((row) => ({ path: cut(row.path, 100), route: row.matches.at(-1) ?? '', inp: row.worst ? round(row.worst) : null, cls: round(row.shifts.value, 3), longTasks: row.longTasks, commits: row.commits, change: changeOf(row) }))

  const report = () => {
    runChecks()
    const now = values()
    return JSON.stringify({
      schema: 'tc96-audit/v1',
      page: location.origin + location.pathname,
      at: new Date().toISOString(),
      viewport: `${innerWidth}x${innerHeight}@${devicePixelRatio}`,
      metrics: Object.fromEntries(METRICS.map((metric) => [metric.key, { value: now[metric.key] === null ? null : round(now[metric.key], metric.key === 'cls' ? 4 : 0), rating: rate(metric, now[metric.key]), good: metric.good, poor: metric.poor }])),
      lcp: state.lcp ? { where: state.lcp.where, file: state.lcp.url ? cleanUrl(state.lcp.url) : '', parts: lcpParts() } : null,
      inp: inpParts(),
      shifts: state.biggestShifts.map(({ value, where }) => ({ value: round(value, 4), where })),
      longTasks: { count: state.longTasks.length, longest: round(Math.max(0, ...state.longTasks.map((task) => task.duration))) },
      scripts: slowScripts(),
      weight: weight(),
      react: reactReport(),
      router: routerReport(),
      routes: routeRows(),
      scores: state.scores,
      checks: state.checks.map(({ items, ...check }) => ({ ...check, items: items.filter((item) => item.where || item.note).map(({ where, note }) => ({ where, note })) })),
      limits: limits(),
      cost: round(state.cost),
    })
  }

  // ---------------------------------------------------------------- the panel

  let host = null
  let shadow = null
  let timer = 0
  const CORNERS = [['bottom', 'right'], ['bottom', 'left'], ['top', 'left'], ['top', 'right']]
  let corner = 0

  const CSS = `
    :host { all: initial; }
    * { box-sizing: border-box; margin: 0; font: 12px/16px system-ui, sans-serif; letter-spacing: normal; }
    .panel { position: fixed; z-index: 2147483647; width: 336px; max-width: calc(100vw - 16px); max-height: calc(100vh - 16px); display: flex; flex-direction: column; color: #fff; background: #191919; border: 1px solid #474747; border-radius: 10px; box-shadow: 0 8px 32px rgb(0 0 0 / .4); color-scheme: dark; overflow: hidden; }
    .bar { display: flex; align-items: center; gap: 2px; padding: 6px 6px 6px 12px; flex: none; }
    .bar strong { flex: 1; font-weight: 600; }
    button { color: inherit; background: none; border: 0; border-radius: 6px; cursor: pointer; text-align: left; }
    button:hover { background: #303030; }
    button:focus-visible, summary:focus-visible, .body:focus-visible { outline: 2px solid #fff; outline-offset: -2px; }
    .bar button { min-width: 28px; height: 28px; padding: 0 6px; text-align: center; }
    .step { padding: 0 12px 8px; height: 24px; color: #d0d0d0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; flex: none; }
    .tiles { display: grid; grid-template-columns: repeat(3, 1fr); gap: 1px; background: #303030; border-block: 1px solid #303030; flex: none; }
    .tile { background: #191919; padding: 8px 10px; height: 86px; overflow: hidden; }
    .label { color: #d0d0d0; }
    .value { font-size: 18px; line-height: 24px; font-weight: 600; white-space: nowrap; }
    .word { white-space: nowrap; color: #d0d0d0; }
    .word b { display: inline-block; width: 12px; font-weight: 700; }
    .meter { position: relative; height: 4px; margin-top: 4px; border-radius: 2px; background: #303030; }
    .fill { height: 4px; border-radius: 2px; min-width: 2px; }
    .tick { position: absolute; top: -2px; width: 1px; height: 8px; background: #a8a8a8; }
    .body { overflow: auto; flex: 1 1 auto; min-height: 0; }
    details { border-bottom: 1px solid #303030; }
    summary { padding: 8px 12px; cursor: pointer; font-weight: 600; }
    summary span { font-weight: 400; color: #d0d0d0; }
    .rows { padding: 0 6px 8px; }
    .row { display: block; width: 100%; min-height: 24px; padding: 4px 6px; overflow-wrap: anywhere; }
    .row small { display: block; color: #a8a8a8; }
    .row b { display: inline-block; width: 14px; font-weight: 700; }
    .foot { display: flex; gap: 4px; padding: 6px; flex: none; }
    .foot button { height: 28px; padding: 0 8px; border: 1px solid #474747; }
    .foot span { flex: 1; align-self: center; color: #a8a8a8; text-align: right; padding-right: 6px; white-space: nowrap; }
    .small .step, .small .body, .small .foot, .small .meter, .small .more { display: none; }
    .small .tile { height: 62px; }
    .mark { position: fixed; z-index: 2147483646; pointer-events: none; outline: 3px solid #fbb315; outline-offset: 2px; box-shadow: 0 0 0 7px #191919; border-radius: 2px; }
    [hidden] { display: none !important; }
  `
  const make = (tag, className, text) => {
    const element = document.createElement(tag)
    if (className) element.className = className
    if (text !== undefined) element.textContent = text
    return element
  }
  const write = (element, text) => {
    if (element.textContent !== text) element.textContent = text
  }
  const button = (text, label, onClick) => {
    const element = make('button', '', text)
    element.type = 'button'
    if (label) {
      element.setAttribute('aria-label', label)
      element.title = label
    }
    element.addEventListener('click', onClick)
    return element
  }

  let hideMark = 0
  const highlight = (element) => {
    if (!element?.isConnected || !shadow) return false
    element.scrollIntoView({ block: 'center', behavior: 'instant' })
    const box = element.getBoundingClientRect()
    let mark = shadow.querySelector('.mark')
    if (!mark) mark = shadow.appendChild(make('div', 'mark'))
    for (const side of ['left', 'top', 'width', 'height']) mark.style[side] = `${box[side]}px`
    mark.hidden = false
    clearTimeout(hideMark)
    hideMark = setTimeout(() => (mark.hidden = true), 3000)
    return true
  }

  const LEVEL = { fail: RATING.poor, look: RATING.improve }
  const checkRows = (area) => state.checks.filter((check) => check.area === area).flatMap((check) => [
    { mark: LEVEL[check.level], text: check.count > 1 ? `${check.what} (${check.count})` : check.what, small: `${check.id} · ${check.topic}` },
    ...check.items.filter((item) => item.where || item.note).map((item) => ({ text: item.where || item.note, small: item.where ? item.note : '', element: item.element, indent: true })),
  ])
  const count = (area) => {
    const checks = state.checks.filter((check) => check.area === area)
    return `${checks.filter((check) => check.level === 'fail').length} to fix, ${checks.filter((check) => check.level === 'look').length} to look at`
  }
  const SECTIONS = [
    { title: 'What makes the numbers', note: () => '', rows: () => {
      const inp = inpParts()
      return [
        ...(state.lcp ? [{ text: `LCP: ${state.lcp.where}`, small: lcpParts().map((part) => `${part.name} ${part.ms} ms (${part.share}%)`).join(' · '), element: state.lcp.element }] : []),
        ...(inp ? [{ text: `INP: ${inp.event} on ${inp.where || '(element gone)'}`, small: `wait ${inp.wait} ms · handlers ${inp.handlers} ms · to paint ${inp.paint} ms`, element: worstInteraction().element }] : []),
        ...state.biggestShifts.map((shift) => ({ text: `Shift ${round(shift.value, 3)}: ${shift.where}`, element: shift.element })),
        ...slowScripts().slice(0, 5).map((row) => ({ text: `${row.ms} ms in ${row.where}`, small: `${row.times}× · ${row.invoker}${row.layout ? ` · ${row.layout} ms of forced layout` : ''}` })),
      ]
    } },
    { title: 'Performance', note: () => count('performance'), rows: () => checkRows('performance') },
    { title: 'Accessibility', note: () => count('accessibility'), rows: () => checkRows('accessibility') },
    { title: 'React', when: () => reactReport(), note: () => {
      const react = reactReport()
      return react ? `${react.version}, ${react.build}${react.commits === null ? '' : `, ${react.commits} commits`}` : 'not on this page'
    }, rows: () => checkRows('react') },
    { title: 'Routes', note: () => {
      const router = routerReport()
      return `${state.routes.length} seen${router ? `, ${router.name}${router.list ? ` with ${router.list.length}` : ''}` : ''}`
    }, rows: () => [...checkRows('router'), ...routeRows().toReversed().slice(0, 12).map((row) => ({ text: row.change?.content ? `${row.path}: ${show('lcp', row.change.content)} to content` : row.path, small: `${row.change?.steps.length ? `${row.change.steps.map((step) => `${step.route} ${step.step} ${step.to === null ? 'running' : `${step.to - step.from} ms`}`).join(' · ')} · ` : ''}slowest interaction ${row.inp === null ? '—' : `${row.inp} ms`} · CLS ${row.cls} · ${row.longTasks} long tasks · ${row.commits} commits` }))] },
  ]

  const ui = { tiles: new Map(), sections: [] }
  const build = () => {
    host = document.createElement('tc96-audit')
    // Closed: axe and the page's own scripts do not read the panel as part of the page.
    shadow = host.attachShadow({ mode: 'closed' })
    // A constructed sheet passes a page policy that forbids <style>.
    const sheet = new CSSStyleSheet()
    sheet.replaceSync(CSS)
    shadow.adoptedStyleSheets = [sheet]
    for (const type of ['pointerdown', 'pointerup', 'mousedown', 'mouseup', 'click', 'keydown', 'keypress', 'keyup']) {
      shadow.addEventListener(type, (event) => {
        state.ownTimes.push(event.timeStamp)
        state.ownTimes.splice(0, state.ownTimes.length - 50)
      }, { capture: true })
      host.addEventListener(type, (event) => event.stopPropagation())
    }

    const panel = make('section', 'panel')
    panel.setAttribute('aria-label', 'Audit indicators')
    const place = () => {
      for (const side of ['top', 'right', 'bottom', 'left']) panel.style[side] = CORNERS[corner].includes(side) ? '8px' : 'auto'
    }
    place()
    const bar = make('div', 'bar')
    const fold = button('–', 'Show only the numbers', () => {
      const small = panel.classList.toggle('small')
      fold.textContent = small ? '+' : '–'
      fold.setAttribute('aria-expanded', String(!small))
    })
    fold.setAttribute('aria-expanded', 'true')
    bar.append(make('strong', '', 'Audit'), button('⤢', 'Move to the next corner', () => {
      corner = (corner + 1) % CORNERS.length
      place()
    }), fold, button('✕', 'Remove the widget', () => api.remove()))
    ui.step = make('div', 'step')
    const tiles = make('div', 'tiles')
    for (const metric of METRICS) {
      const tile = make('div', 'tile')
      const label = make('div', 'label', metric.label)
      label.title = `${metric.name}: good up to ${show(metric.key, metric.good)}${metric.poor === null ? '' : `, poor above ${show(metric.key, metric.poor)}`}`
      const value = make('div', 'value')
      const word = make('div', 'word')
      const mark = make('b')
      const text = make('span')
      word.append(mark, text)
      const meter = make('div', 'meter')
      const fill = meter.appendChild(make('div', 'fill'))
      const end = (metric.poor ?? metric.good * 2) * 1.25
      for (const limit of [metric.good, metric.poor].filter(Boolean)) {
        const tick = meter.appendChild(make('div', 'tick'))
        tick.style.left = `${(limit / end) * 100}%`
      }
      tile.append(label, value, word, meter)
      tiles.append(tile)
      ui.tiles.set(metric.key, { metric, value, mark, text, fill, end })
    }
    const body = make('div', 'body')
    for (const section of SECTIONS) {
      const details = make('details')
      const summary = make('summary', '', `${section.title} `)
      const note = summary.appendChild(make('span'))
      const rows = make('div', 'rows')
      details.append(summary, rows)
      details.addEventListener('toggle', paint)
      body.append(details)
      ui.sections.push({ section, details, note, rows, drawn: '' })
    }
    const foot = make('div', 'foot')
    ui.said = make('span')
    ui.said.setAttribute('role', 'status')
    foot.append(button('Check again', '', () => {
      runChecks()
      paint()
      write(ui.said, 'checked')
    }), button('Copy report', '', async () => {
      try {
        await navigator.clipboard.writeText(report())
        write(ui.said, 'copied')
      } catch {
        write(ui.said, 'the page refused the copy')
      }
    }), ui.said)
    panel.append(bar, ui.step, tiles, body, foot)
    shadow.append(panel)
  }

  const paint = () => {
    if (!host) return
    if (!host.isConnected) document.documentElement.append(host)
    if (state.stale) runChecks()
    const now = values()
    write(ui.step, state.step || [`${location.pathname}`, ...Object.entries(state.scores).map(([name, score]) => `${name} ${score}`)].join(' · '))
    for (const [key, tile] of ui.tiles) {
      const value = now[key]
      const rating = RATING[rate(tile.metric, value)]
      const before = setup.baseline?.[key]
      write(tile.value, show(key, value))
      write(tile.mark, rating.mark)
      tile.mark.style.color = rating.color
      write(tile.text, typeof before === 'number' ? `was ${show(key, before)}` : key === 'inp' && value === null ? 'click or type' : rating.word)
      tile.text.title = rating.word
      tile.fill.style.background = rating.color
      tile.fill.style.width = `${Math.min(100, ((value ?? 0) / tile.end) * 100)}%`
    }
    for (const row of ui.sections) {
      const { section, details, note, rows } = row
      details.hidden = section.when ? !section.when() : false
      write(note, section.note())
      if (!details.open) continue
      const list = section.rows()
      const drawn = JSON.stringify(list.map(({ text, small }) => [text, small]))
      if (drawn === row.drawn) continue
      row.drawn = drawn
      rows.replaceChildren(...(list.length === 0 ? [make('div', 'row', 'Nothing found')] : list.map((item) => {
        const line = item.element ? button('', '', () => write(ui.said, highlight(item.element) ? 'shown on the page' : 'no longer on the page')) : make('div')
        line.className = 'row'
        if (item.indent) line.style.paddingLeft = '20px'
        if (item.mark) {
          const mark = line.appendChild(make('b', '', item.mark.mark))
          mark.style.color = item.mark.color
        }
        line.append(item.text)
        if (item.small) line.append(make('small', '', item.small))
        return line
      })))
    }
  }

  // ---------------------------------------------------------------- life

  const quiet = new AbortController()
  for (const type of ['pointerdown', 'keydown', 'wheel', 'scroll', 'touchmove']) {
    window.addEventListener(type, (event) => {
      state.lastInput = event.timeStamp
      if (event.target !== host) state.firstTouch ??= { type, at: event.timeStamp, where: event.target === document ? 'the page' : describe(event.target) }
      if (event.target !== host && /pointerdown|keydown/.test(type)) state.firstInput = Math.min(state.firstInput, event.timeStamp)
    }, { capture: true, passive: true, signal: quiet.signal })
  }
  window.navigation?.addEventListener('currententrychange', (event) => {
    if (location.pathname === route().path) return
    const row = newRoute(event.navigationType ?? 'push')
    state.routes.push(row)
    watchLoading(row)
    setTimeout(settle, 1000, row)
  }, { signal: quiet.signal })
  performance.setResourceTimingBufferSize(3000)

  // Earlier, the panel itself would be the first paint of the page.
  const mountWhenPainted = () => {
    const loaded = document.readyState === 'complete' && navigation?.loadEventEnd > 0
    const waited = performance.now() - startedAt > 10000
    if ((loaded && (state.fcp !== null || performance.now() > navigation.loadEventEnd + 3000)) || (waited && document.body)) {
      build()
      runChecks()
      paint()
      clearInterval(timer)
      timer = setInterval(paint, 500)
    }
  }
  timer = setInterval(mountWhenPainted, 100)

  let back
  const api = {
    report,
    step(text) {
      state.step = cut(String(text), 80)
      paint()
      return 'shown'
    },
    score(name, value) {
      state.scores[name] = value
      paint()
      return 'shown'
    },
    seen: () => state.routes.length,
    // The first change after "seen", once it is quiet.
    async change(seen) {
      const until = performance.now() + 20000
      while (performance.now() < until) {
        const row = state.routes.at(-1)
        if (state.routes.length > seen && row.settled) return JSON.stringify(routeRows().at(-1))
        if (state.routes.length <= seen && until - performance.now() < 15000) return 'the address did not change'
        await new Promise((resolve) => setTimeout(resolve, 200))
      }
      return 'the page did not get quiet in 20 s'
    },
    router: () => JSON.stringify(routerReport()),
    async quiet() {
      const until = performance.now() + 15000
      const last = () => Math.max(loadEnd(), ...performance.getEntriesByType('resource').map((entry) => entry.responseEnd))
      while (performance.now() < until && (state.router?.state.isLoading || performance.now() - last() < 1000)) await new Promise((resolve) => setTimeout(resolve, 200))
      return 'quiet'
    },
    aside() {
      if (!host) return 'no panel'
      clearTimeout(back)
      host.style.pointerEvents = 'none'
      back = setTimeout(() => host?.style.removeProperty('pointer-events'), 3000)
      return 'aside'
    },
    remove() {
      clearInterval(timer)
      clearTimeout(back)
      state.undo.forEach((undo) => undo())
      quiet.abort()
      observers.forEach((observer) => observer.disconnect())
      host?.remove()
      host = null
      delete window.__tc96Audit
      return 'removed'
    },
  }
  window.__tc96Audit = api
})()
//# sourceURL=tc96-audit-widget.js

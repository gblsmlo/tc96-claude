// Runs in the page before React loads (navigate_page --initScript). It stands where React DevTools
// does, reads each commit, and answers window.__reactProbe.start() and .stop().
;(() => {
  if (window.__reactProbe) return
  const PERFORMED_WORK = 1
  const COMPONENT_TAGS = new Set([0, 1, 11, 14, 15]) // function, class, forwardRef, memo, simple memo
  const MAX_ROWS = 15
  const renderers = new Map()
  let run = null
  let timers = 0
  let listeners = 0

  const nameOf = (type) => {
    if (!type) return 'Anonymous'
    if (typeof type === 'function') return type.displayName || type.name || 'Anonymous'
    return type.displayName || nameOf(type.type || type.render)
  }

  // A function with the same source may still close over another value: the skill says how to read it.
  const sameContent = (a, b) => {
    if (typeof a === 'function' && typeof b === 'function') return String(a) === String(b)
    if (typeof a !== 'object' || typeof b !== 'object' || !a || !b) return false
    if (a.$$typeof || b.$$typeof) return false
    try {
      const text = JSON.stringify(a)
      return text.length < 20000 && text === JSON.stringify(b)
    } catch {
      return false
    }
  }

  const NEW_IDENTITY = '(new identity, same content)'

  const changedProps = (before, after) => {
    const changes = []
    for (const key of new Set([...Object.keys(before || {}), ...Object.keys(after || {})])) {
      if (Object.is(before?.[key], after?.[key])) continue
      changes.push(sameContent(before?.[key], after?.[key]) ? `${key} ${NEW_IDENTITY}` : key)
    }
    return changes
  }

  const stateChanged = (before, after) => {
    if (after.tag === 1) return before.memoizedState !== after.memoizedState
    let previous = before.memoizedState
    let next = after.memoizedState
    while (previous && next && typeof next === 'object' && 'next' in next) {
      if (next.queue && !Object.is(previous.memoizedState, next.memoizedState)) return true
      previous = previous.next
      next = next.next
    }
    return false
  }

  const changedContexts = (before, after) => {
    const names = new Set()
    let previous = before.dependencies?.firstContext
    let next = after.dependencies?.firstContext
    while (previous && next) {
      if (!Object.is(previous.memoizedValue, next.memoizedValue)) {
        const label = `context ${next.context?.displayName ?? ''}`.trim()
        names.add(sameContent(previous.memoizedValue, next.memoizedValue) ? `${label} ${NEW_IDENTITY}` : label)
      }
      previous = previous.next
      next = next.next
    }
    return [...names]
  }

  const record = (fiber, before) => {
    const row = run.components.get(fiber.type) || { name: nameOf(fiber.type), updates: 0, renders: 0, mounts: 0, avoidable: 0, self: 0, why: new Map(), compiled: false }
    run.components.set(fiber.type, row)
    row.compiled ||= Boolean(fiber.updateQueue?.memoCache)
    if (fiber.actualDuration !== undefined) {
      run.timed = true
      let self = fiber.actualDuration
      for (let child = fiber.child; child; child = child.sibling) self -= child.actualDuration || 0
      row.self += Math.max(0, self)
    }
    if (!before) {
      row.mounts += 1
      return
    }
    row.renders += 1
    const reasons = []
    if (stateChanged(before, fiber)) {
      reasons.push('state')
      row.updates += 1
    }
    for (const context of changedContexts(before, fiber)) reasons.push(context)
    const props = changedProps(before.memoizedProps, fiber.memoizedProps)
    reasons.push(...props.map((prop) => `prop ${prop}`))
    if (reasons.every((reason) => reason.endsWith(NEW_IDENTITY))) row.avoidable += 1
    if (reasons.length === 0) reasons.push('parent rendered, nothing changed')
    const why = reasons.join('; ')
    row.why.set(why, (row.why.get(why) || 0) + 1)
  }

  const visit = (first, mounting) => {
    const stack = first ? [[first, mounting]] : []
    while (stack.length > 0) {
      const [fiber, isNew] = stack.pop()
      if (fiber.sibling) stack.push([fiber.sibling, mounting && isNew])
      const before = isNew ? null : fiber.alternate
      if (COMPONENT_TAGS.has(fiber.tag) && (!before || (fiber.flags & PERFORMED_WORK) === PERFORMED_WORK)) record(fiber, before)
      if (fiber.child && (!before || fiber.child !== before.child)) stack.push([fiber.child, !before])
    }
  }

  const onCommit = (id, root) => {
    if (!run) return
    const started = performance.now()
    run.commits += 1
    const current = root.current
    if (current.alternate?.memoizedState?.element) visit(current.child, false)
    else visit(current.child, true)
    run.probe += performance.now() - started
  }

  const wrap = (hook) => {
    const commit = hook.onCommitFiberRoot
    const inject = hook.inject
    hook.inject = function (renderer) {
      const id = inject ? inject.apply(this, arguments) : renderers.size + 1
      renderers.set(id, renderer)
      return id
    }
    hook.onCommitFiberRoot = function (id, root) {
      try {
        onCommit(id, root)
      } catch (error) {
        if (run) run.error = String(error)
      }
      return commit?.apply(this, arguments)
    }
    return hook
  }
  if (window.__REACT_DEVTOOLS_GLOBAL_HOOK__) wrap(window.__REACT_DEVTOOLS_GLOBAL_HOOK__)
  else {
    window.__REACT_DEVTOOLS_GLOBAL_HOOK__ = wrap({
      renderers,
      supportsFiber: true,
      checkDCE() {},
      onScheduleFiberRoot() {},
      onCommitFiberUnmount() {},
    })
  }

  // Effects with no cleanup show as timers and listeners that only grow.
  const active = new Set()
  const { setInterval: realSet, clearInterval: realClear } = window
  window.setInterval = (...args) => {
    const id = realSet(...args)
    active.add(id)
    timers = active.size
    return id
  }
  window.clearInterval = (id) => {
    active.delete(id)
    timers = active.size
    realClear(id)
  }
  const registered = new WeakMap()
  const keyOf = (type, options) => `${type}:${typeof options === 'object' && options ? Boolean(options.capture) : Boolean(options)}`
  for (const target of [window, document]) {
    const { addEventListener: add, removeEventListener: remove } = target
    target.addEventListener = function (type, handler, options) {
      if (handler && !options?.once) {
        const keys = registered.get(handler) || new Set()
        registered.set(handler, keys)
        const key = `${target === window}:${keyOf(type, options)}`
        if (!keys.has(key)) {
          keys.add(key)
          listeners += 1
          options?.signal?.addEventListener('abort', () => keys.delete(key) && (listeners -= 1))
        }
      }
      return add.call(target, type, handler, options)
    }
    target.removeEventListener = function (type, handler, options) {
      if (handler && registered.get(handler)?.delete(`${target === window}:${keyOf(type, options)}`)) listeners -= 1
      return remove.call(target, type, handler, options)
    }
  }

  const observe = (type, options, each) => {
    try {
      new PerformanceObserver((list) => run && list.getEntries().filter((entry) => entry.startTime >= run.at).forEach(each)).observe({ type, ...options })
    } catch {
      // The browser has no such entry type: the report shows none.
    }
  }
  observe('event', { durationThreshold: 16 }, (entry) => {
    if (!entry.interactionId) return
    const kept = run.interactions.get(entry.interactionId)
    if (!kept || kept.duration < entry.duration) run.interactions.set(entry.interactionId, entry)
  })
  observe('longtask', {}, (entry) => run.longTasks.push(Math.round(entry.duration)))
  observe('layout-shift', {}, (entry) => {
    if (!entry.hadRecentInput) run.shift += entry.value
  })

  const page = () => ({ nodes: document.getElementsByTagName('*').length, intervals: timers, listeners })
  const round = (value) => Math.round(value * 10) / 10

  window.__reactProbe = {
    start() {
      run = {
        at: performance.now(), commits: 0, probe: 0, shift: 0, timed: false, error: null, before: page(),
        components: new Map(), interactions: new Map(), longTasks: [],
      }
      return renderers.size > 0 ? 'recording' : 'recording; React has not loaded on this page'
    },
    async stop() {
      if (!run) return 'not recording: call start first'
      await new Promise((resolve) => setTimeout(resolve, 300))
      const done = run
      run = null
      const renderer = [...renderers.values()][0]
      const rows = [...done.components.values()].sort((a, b) => b.self - a.self || b.renders + b.mounts - a.renders - a.mounts)
      const total = rows.reduce((sum, row) => sum + row.self, 0)
      const after = page()
      const top = (map, count) => [...map].sort((a, b) => b[1] - a[1]).slice(0, count).map(([text, times]) => `${times}x ${text}`)
      const slowest = [...done.interactions.values()].sort((a, b) => b.duration - a.duration).slice(0, 5)
      return [
        `react: ${renderer?.version ?? 'not found'}, ${renderer?.bundleType === 1 ? 'development build: times rank, they are not what a person gets' : 'production build'}${rows.some((row) => row.compiled) ? ', React Compiler on' : ''}`,
        `commits: ${done.commits}; render time: ${done.timed ? `${round(total)} ms` : 'not in this build'}; components rendered: ${rows.reduce((sum, row) => sum + row.renders + row.mounts, 0)}`,
        `interactions: ${done.interactions.size === 0 ? 'none over 16 ms' : slowest.map((entry) => `${entry.name} ${Math.round(entry.duration)} ms (wait ${round(entry.processingStart - entry.startTime)}, handlers ${round(entry.processingEnd - entry.processingStart)}, to paint ${round(entry.startTime + entry.duration - entry.processingEnd)})`).join('; ')}`,
        `long tasks: ${done.longTasks.length === 0 ? 'none' : done.longTasks.map((time) => `${time} ms`).join(', ')}; layout shift: ${Math.round(done.shift * 1000) / 1000}`,
        `page: ${Object.keys(after).map((key) => `${key} ${done.before[key]} -> ${after[key]}`).join('; ')}`,
        `started by: ${rows.filter((row) => row.updates > 0).map((row) => `${row.name} (state, ${row.updates}x)`).slice(0, 5).join(', ') || 'no state change in a mounted component'}`,
        'component | renders | avoidable | mounts | self ms | why',
        ...rows.slice(0, MAX_ROWS).map((row) => `${row.name} | ${row.renders} | ${row.avoidable} | ${row.mounts} | ${done.timed ? round(row.self) : '-'} | ${top(row.why, 2).join(' / ') || 'mounted'}`),
        ...(rows.length > MAX_ROWS ? [`[...] ${rows.length - MAX_ROWS} more components`] : []),
        `probe: ${round(done.probe)} ms of its own${done.error ? `; error: ${done.error}` : ''}`,
      ].join('\n')
    },
  }
})()

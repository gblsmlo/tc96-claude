// Read-only measures for the skill visual-consistency. measure.sh appends the call.
// A difference of up to 1 px is rounding, not a defect.
const near = (values) => Math.max(...values) - Math.min(...values) <= 1
const round = (value) => Math.round(value * 10) / 10
const visible = (element) => {
  const box = element.getBoundingClientRect()
  return box.width > 0 && box.height > 0 && getComputedStyle(element).visibility !== 'hidden'
}
const label = (element) => {
  const name = typeof element.className === 'string' ? element.className.trim().split(/\s+/)[0] : ''
  return element.tagName.toLowerCase() + (element.id ? `#${element.id}` : name ? `.${name}` : '')
}

// The visible children by tag and order ("p", "p 2"), so that a missing optional part does not
// shift the others. A lone wrapper is opened.
const partsOf = (item) => {
  let root = item
  while (root.children.length === 1 && root.firstElementChild.children.length > 0) root = root.firstElementChild
  const seen = {}
  const parts = new Map()
  for (const child of root.children) {
    if (!visible(child)) continue
    const tag = child.tagName.toLowerCase()
    seen[tag] = (seen[tag] ?? 0) + 1
    parts.set(seen[tag] === 1 ? tag : `${tag} ${seen[tag]}`, child.getBoundingClientRect())
  }
  return parts
}

const groupBy = (items, startOf) => {
  const groups = []
  for (const item of items) {
    const group = groups.find((each) => near([startOf(each[0].box), startOf(item.box)]))
    if (group) group.push(item)
    else groups.push([item])
  }
  return groups.filter((group) => group.length > 1)
}

// Parts of a group that share neither their start, their end nor their center.
const raggedParts = (group, startOf, endOf) => {
  const lines = []
  for (const name of new Set(group.flatMap((item) => [...item.parts.keys()]))) {
    const boxes = group.map((item) => item.parts.get(name)).filter(Boolean)
    if (boxes.length < 2) continue
    const starts = boxes.map(startOf)
    const ends = boxes.map(endOf)
    if (near(starts) || near(ends) || near(starts.map((start, i) => (start + ends[i]) / 2))) continue
    lines.push(`  <${name}> starts at ${starts.map(round).join(', ')}`)
  }
  return lines
}

const STYLES = ['paddingTop', 'paddingRight', 'paddingBottom', 'paddingLeft', 'columnGap', 'rowGap',
  'borderTopLeftRadius', 'borderTopWidth', 'boxShadow', 'fontSize', 'lineHeight', 'textAlign']

const count = (values) => {
  const counts = new Map()
  for (const value of values) counts.set(value, (counts.get(value) ?? 0) + 1)
  return [...counts].sort((a, b) => b[1] - a[1])
}

const probe = {
  items(selector) {
    const items = [...document.querySelectorAll(selector)].filter(visible)
      .map((element) => ({ element, box: element.getBoundingClientRect(), parts: partsOf(element) }))
    if (items.length < 2) return `${items.length} visible items match ${selector}: nothing to compare`
    const out = [`${items.length} visible items match ${selector}`]
    const top = (box) => box.top + scrollY, bottom = (box) => box.bottom + scrollY
    const left = (box) => box.left + scrollX, right = (box) => box.right + scrollX
    for (const row of groupBy(items, top)) {
      const heights = row.map((item) => item.box.height)
      const found = raggedParts(row, top, bottom)
      if (!near(heights)) found.unshift(`  heights ${heights.map(round).join(', ')}`)
      out.push(`side by side at y ${round(top(row[0].box))}, ${row.length} items: ${found.length ? 'DIFFER' : 'aligned'}`, ...found)
    }
    for (const column of groupBy(items, left)) {
      const widths = column.map((item) => item.box.width)
      const found = raggedParts(column, left, right)
      if (!near(widths)) found.unshift(`  widths ${widths.map(round).join(', ')}`)
      out.push(`one above the other at x ${round(left(column[0].box))}, ${column.length} items: ${found.length ? 'DIFFER' : 'aligned'}`, ...found)
    }
    const styles = STYLES.flatMap((name) => {
      const counts = count(items.map((item) => getComputedStyle(item.element)[name]))
      return counts.length > 1 ? [`  ${name}: ${counts.map(([value, times]) => `${value} (${times})`).join(', ')}`] : []
    })
    out.push(styles.length ? 'styles: DIFFER' : 'styles: the same', ...styles)
    return out.join('\n')
  },

  values(selector) {
    const root = document.querySelector(selector)
    if (!root) return `nothing matches ${selector}`
    const elements = [root, ...root.querySelectorAll('*')].filter((element) => visible(element) && !element.closest('svg'))
    const found = { spacing: [], 'font size': [], radius: [], shadow: [] }
    for (const element of elements) {
      const style = getComputedStyle(element)
      const typed = element.computedStyleMap()
      const add = (kind, value) => { if (value && !['0px', 'none', 'normal'].includes(value)) found[kind].push([value, element]) }
      for (const side of ['top', 'right', 'bottom', 'left']) {
        add('spacing', style.getPropertyValue(`padding-${side}`))
        // An automatic margin is a placement, not a chosen value.
        if (typed.get(`margin-${side}`)?.toString() !== 'auto') add('spacing', style.getPropertyValue(`margin-${side}`))
      }
      if (/flex|grid/.test(style.display)) { add('spacing', style.rowGap); add('spacing', style.columnGap) }
      if ([...element.childNodes].some((node) => node.nodeType === 3 && node.data.trim())) add('font size', style.fontSize)
      add('radius', style.borderTopLeftRadius)
      add('shadow', style.boxShadow)
    }
    return Object.entries(found).map(([kind, uses]) => {
      const lines = count(uses.map(([value]) => value)).map(([value, times]) =>
        `  ${value} (${times})${times <= 2 ? ` ${label(uses.find((use) => use[0] === value)[1])}` : ''}`)
      return [`${kind}: ${lines.length} values`, ...lines].join('\n')
    }).join('\n')
  },
}

---
description: The CSS of the consistency fixes that are easy to get wrong, with their Tailwind classes and what each one still lets through.
---

# Fixes

Written in plain CSS; use the project's own way of styling, and its tokens in
place of the numbers.

## Contents

1. Cards of one height
2. Parts of cards on shared rows
3. An element at the end of a row
4. Labels and values in columns
5. A column of numbers
6. Sources

## 1. Cards of one height

The grid already stretches its cells. The card fills the cell, and the last part
goes to the bottom.

```css
.grid { display: grid; gap: var(--space-4) }
.card { display: flex; flex-direction: column; height: 100% }
.card > footer { margin-top: auto }
```

Tailwind: `flex h-full flex-col`; `mt-auto` on the footer. `height: 100%` is
needed only when something sits between the grid and the card, a link or an
`li`. This lines up the footers and nothing between (`CONSIST-06`).

## 2. Parts of cards on shared rows

```css
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(16rem, 1fr)); gap: var(--space-4) }
.card { display: grid; grid-row: span 3; grid-template-rows: subgrid; row-gap: var(--space-2) }
.card > h3 { grid-row: 1 }
.card > p { grid-row: 2 }
.card > footer { grid-row: 3 }
```

Tailwind: `row-span-3 grid grid-rows-subgrid gap-y-2`; `row-start-1` and so on
in the parts.

- The span is the number of parts, the optional ones counted.
- With no `row-gap` of its own, the card takes the one of the grid between its
  parts.
- `grid-template-rows` on the grid covers only the first line of cards. Leave it
  out when the cards wrap: the rows are then created with automatic height.
- Each wrapper between the grid and the parts must pass the rows on with
  `subgrid`, or the parts are not in the shared rows.

## 3. An element at the end of a row

```css
.row { display: flex; align-items: center; gap: var(--space-2) }
.row > .text { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap }
.row > .end { flex-shrink: 0 }
```

Tailwind: `flex items-center gap-2`; `min-w-0 flex-1 truncate`; `shrink-0`.
Where the text is not to be cut (`CONSIST-09`), drop the last three properties
of `.text` and add `overflow-wrap: anywhere`; `min-width: 0` stays
(`CONSIST-07`).

Several elements at the end, of different widths, line up only when the list
owns the columns: `grid-template-columns: 1fr auto auto` on the list, and on
each row `display: grid; grid-column: 1 / -1; grid-template-columns: subgrid`.

## 4. Labels and values in columns

```css
dl { display: grid; grid-template-columns: fit-content(40%) minmax(0, 1fr); gap: var(--space-1) var(--space-4) }
dd { margin: 0 }
```

Tailwind: `grid grid-cols-[fit-content(40%)_minmax(0,1fr)] gap-x-4 gap-y-1`.
A `div` around each pair hides the pair from the grid: give it
`display: contents`, or the subgrid of § 3.

## 5. A column of numbers

```css
th.number, td.number { text-align: end; font-variant-numeric: tabular-nums }
```

Tailwind: `text-end tabular-nums`. The number of decimals comes from the
formatter (`Intl.NumberFormat` with `minimumFractionDigits` and
`maximumFractionDigits`), once per column.

## 6. Sources

- [MDN: Subgrid](https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_grid_layout/Subgrid)
- [MDN: min-width](https://developer.mozilla.org/en-US/docs/Web/CSS/min-width)
- [MDN: font-variant-numeric](https://developer.mozilla.org/en-US/docs/Web/CSS/font-variant-numeric)

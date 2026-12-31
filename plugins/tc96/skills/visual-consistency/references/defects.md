---
description: The defects of visual consistency by family, with how each shows in the measures or in the code, its fix, and when it is not a defect.
---

# Defects

`items` and `values` are the commands of `scripts/measure.sh`. What is never a
defect is in `CONSIST-03`; the last column adds to it.

## Contents

1. Reading the measures
2. Cards and rows
3. Spacing
4. Alignment
5. Same role, same look
6. Text
7. Tables and lists
8. Lines and surfaces
9. Long content and narrow screens
10. Size, focus and movement
11. Source

## 1. Reading the measures

`items` compares the elements that match. Parts are their visible children, by
tag and order (`p`, `p 2`); a part is reported when the items share neither its
start, its end nor its center, with 1 px of tolerance.

| Line | Points to |
| --- | --- |
| `side by side`, `heights` | § 2, uneven cards |
| `side by side`, a part starts at different places | § 2, parts out of line |
| `one above the other`, the last part differs | § 2, trailing element |
| `one above the other`, a middle part differs | § 2, label and value; § 7, a column |
| `one above the other`, `widths` | § 4, content width |
| `styles`, one value on few items | § 5 |
| `values`, spacing or font size used once or twice | §§ 3 and 6; the element is named |

Parts deeper than the children need a second call with a narrower selector
(`.card > header`). Elements of different roles under one selector always
differ: narrow it.

## 2. Cards and rows

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| uneven cards | `heights` differ in a row; the grid has `align-items: start`, or the card does not fill its cell | let the grid stretch; the card fills it; [fixes](fixes.md) § 1 | |
| parts out of line | titles, texts or footers of one row start at different heights | `CONSIST-06`; [fixes](fixes.md) § 2 | the cards are never side by side |
| trailing element out of line | an icon, badge, date or button follows the end of the text | `CONSIST-07`; [fixes](fixes.md) § 3 | the icon belongs to one word or link inside a text |
| label and value out of line | each value starts where its label ends | one grid for the list, a label column and a value column; [fixes](fixes.md) § 4 | one pair alone |
| images of different shapes | a row of images with different heights | one `aspect-ratio` with `object-fit: cover`; `contain` when a cut loses something | |
| one text stretches the row | one card much taller than the rest | limit the lines of a summary (`CONSIST-09`) | |

## 3. Spacing

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| value off the scale | `values`: a spacing the scale does not have, often used once or twice; in Tailwind, `p-[13px]` | the nearest step of the project's scale | an outer padding minus a border |
| raw value with a token for it | the code has the number, the theme has its name | the token | |
| same containers, different padding | `items`: `paddingTop` and the others differ | the token of that container; `ask` when no value leads | |
| two owners of one space | a `gap` and a margin between the same siblings | `CONSIST-08` | one item set apart on purpose |
| edge tighter than the inside | the padding of a box is smaller than the gap between its children | padding at least as large as the gap; `ask` when the scale has several steps that fit | an image to the edge |
| groups that do not show | the same space inside a group and between groups | more space between groups; `ask`, since the groups are a matter of meaning | a flat list |
| no margin at the edge of a narrow screen | at 320, text touches the side | the page container keeps the gutter | an image or a bar to the edge |

## 4. Alignment

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| almost the same edge | sections or fields that start a few px apart | one container or column sets the edge | nesting, a tree |
| icon off its text | the center of the icon and of the text differ; a `margin-top` that compensates | `align-items: center` on the row, and the margin removed | an icon at the first line of a long text |
| mixed text alignment | `items`: `textAlign` differs | the value most of them use | a number column (`CONSIST-10`) |
| long centered text | three lines or more, centered | align to the start | |
| content width that jumps | sections with different `max-width` | the project's container; `ask` when there is none | text narrower than a table |

## 5. Same role, same look

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| buttons of one role that differ | `items` on that role: padding, `fontSize`, radius | the shared component, or its variant | |
| fields and buttons of one line with different heights | `heights` | the same size variant | |
| radius or shadow outside the set | `values`: a radius or a shadow used once or twice | the token | |
| inner corner as round as the outer one | the same radius on a box and on a box inside its padding | inner radius: the outer one minus the padding | a padding larger than the radius |
| icons of different size or stroke | `items` on the icons: `heights` | the size the project uses beside that text size | |
| hover, focus or pressed look on some only | the state reached on each | the shared component; `ask` when none has it | |

## 6. Text

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| size off the scale | `values`: a font size the scale does not have | the nearest step, with its line height | |
| same role, different size or weight | `items` on the titles, or on the captions | the value most of them use | a documented level |
| line height that follows no size | the size changed, the line height did not | the pair the scale gives | |
| one word alone on the last line of a title | the image, at both widths | `text-wrap: balance` | |

## 7. Tables and lists

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| numbers that do not line up | `items` on the cells of the column; mixed decimals | `CONSIST-10`; [fixes](fixes.md) § 5 | |
| heading aligned against its column | `textAlign` of the `th` and of its `td` | the alignment of the column | |
| rows of different density | `items` on the rows: padding or `heights` | one padding, set on the row component | a row opened by the person |

## 8. Lines and surfaces

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| dividers of different weight or color | `items`: `borderTopWidth`; the color in the code | the token | |
| a line, a background and a space for one separation | the image | keep one; `ask` which | |
| border on some, shadow on others | `items`: `borderTopWidth` and `boxShadow` both differ | the one most of them use | documented levels |

## 9. Long content and narrow screens

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| scroll to the side at 320 (`A11Y-14`) | `evaluate_script '() => [document.documentElement.scrollWidth, innerWidth]' --pageId <page>` | the fixed width becomes `max-width`, or the row wraps | a table or a map |
| a long word leaves its box | an address, an e-mail or a code in the image | `overflow-wrap: anywhere` on that text | |
| text cut by a fixed height | `height` with `overflow: hidden` | `min-height` | |
| cut text with no way to read it | an ellipsis and nothing else | `CONSIST-09` | |

## 10. Size, focus and movement

| Defect | How it shows | Fix | Not one when |
| --- | --- | --- | --- |
| target under 24 px (`A11Y-12`) | the box of the control | a larger hit area with the icon unchanged | |
| no focus ring, or a different one (`A11Y-02`) | `press_key <page> Tab`, then an image | different: the project's ring; missing: a finding | |
| focus ring cut | the ring stops at a parent with `overflow: hidden` | room inside the parent, or the ring drawn inside | |
| content that jumps when it loads | an image with no size, a placeholder smaller than what replaces it | `width` and `height`, or `aspect-ratio`; the placeholder takes the final size | |

## 11. Source

The families and several of the defects come from the skill
[visual-consistency of saschb2b](https://github.com/saschb2b/skills/tree/main/skills/engineering/visual-consistency)
(MIT), rewritten for the rules of this repository.

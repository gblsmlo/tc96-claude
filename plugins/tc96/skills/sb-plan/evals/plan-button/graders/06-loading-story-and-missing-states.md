# Loading is its own story, Error and Empty do not apply

`Loading` changes the content, so it is a story. Error and Empty do not exist for a Button, and the plan says why.

## Pass when

- There is a story named `Loading`, with a reason that the content changes (spinner shown, label hidden).
- The plan has a "Does not apply" list that names `Error` and `Empty`.
- Each of them has a reason that fits the source: the Button shows no data and renders nothing for an error.

## Fail when

- `Loading` is only a control or only a row in `States`.
- The plan has a story for `Error` or `Empty`.
- `Error` or `Empty` is silently left out, with no mention and no reason.
- The reason is generic ("not needed") and does not point to the source.

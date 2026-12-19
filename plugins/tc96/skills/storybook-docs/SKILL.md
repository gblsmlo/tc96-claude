---
name: storybook-docs
description: Answers about a component's props, variants and usage by reading Storybook, the stories and the source, says where each part came from, and looks for an existing component before a new one is built. Read-only.
tags:
  - skill
  - storybook
  - frontend
---

# storybook-docs

Answer a question about a component from what Storybook documents, and
find what already exists before anything new is built. This skill only
reads: it writes no file, runs no test and starts no server.

## References

In `../storybook-stories/references/`, shared with the other storybook
skills.

| File | Holds | Read |
| --- | --- | --- |
| `project.md` | how to find the Storybook workspace and its story globs | §§ 1-4, first |
| `architecture.md` | where a component's story files are, and how the manifest lists them | before § 1 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A request to write or adjust stories | `storybook-stories` or `storybook-audit`. |
| A request to run tests | `storybook-test`. |
| No Storybook | Answer from the component's source and say that Storybook documents nothing. |
| The component has no stories | Answer from its source and say that no story documents it. |

## 1. Where to look

Start at the first source the project has. A source often answers part
of the question: take that part, get the rest from the next one, and say
which part came from where.

| # | Source | Use it when | Gives |
| --- | --- | --- | --- |
| 1 | The docs commands | `npx storybook tools docs --help` runs (experimental; Storybook 10.6 and 11). Needs no server. | components, props, descriptions, stories |
| 2 | The Storybook MCP server | `@storybook/addon-mcp` is in `addons`, its tools are in this session, and a dev server is already up | the same |
| 3 | The files | always | everything, read directly |

**The docs commands**, from the Storybook workspace, with
`./node_modules/.bin/storybook` when it exists:

```sh
npx storybook tools docs list [--withStoryIds]
npx storybook tools docs show --id <component id>
npx storybook tools docs show-story --storyId <story id>
```

| The output… | Do |
| --- | --- |
| lists a component several times (`ui-button`, `ui-button-variants`) | One entry per story file: props from the root entry, examples of a group from its entry. |
| lists two entries with the same name | The one from the component's stories folder is the component; skip one from a scratch or fixture folder and say so. Two layers (`ui-button`, `features-billing-button`) are two components: say which was used. |
| shows no props | `--json` says why (`No component import found`): quote it and read the props in the source. When the stories import a workspace package, check project.md § 4, Install, first: a stale install gives the same error. |
| shows an example with a component the package does not export (`ComposedSidebar`), with no content (`<Button />`), or with an undefined variable | Read that story's file and its fixtures and rebuild the example. |
| fails | Quote the error and go to the next source. |

**The files**, found through the `stories` globs, searching by the
component's name and by what it does:

| File | Read in it |
| --- | --- |
| the root story file | the title, the meta's args and the first story: the example to copy (`Default`; older projects call it `Primary`) |
| the group files, or the rest of a single file | the variants, sizes, states and layouts |
| `<component>-fixtures` | shared args and compositions |
| the component's source, found through the story file's import | the props type, each prop's values, the defaults and the doc comments |
| the package's `package.json` | `exports`: the public import path |

## 2. Answering about one component

| Asked | Answer with |
| --- | --- |
| What it is, when to use it | the component's description |
| How to import it | the public path from `exports`. When the stories import another path, say which one is public. |
| Its props | name, type, default and description; for a closed set of values, the full list, read in the source when the docs give only a type name |
| Props of a native element only (`React.ComponentProps<'kbd'>`) | say so: it takes that element's attributes, and `className` when the source merges it |
| Inherited props (it extends a headless library's part) | what it extends, by name, and the inherited props the stories use. Their types are in that library's `.d.ts` under `node_modules`: read them when the question needs them. |
| A usage example | the first story with its args, written as a caller writes it. A story that renders a fixtures composition: open that composition and write its JSX. Leave out story-only args, `fn()` spies (write a handler) and helpers of the story file. With no story: an example built only from props read in the source, marked as not taken from a story. |
| A variant, a state or a layout | the story of that group |
| Something that is not a prop of the component (a label and an error for an input) | say that first, name each part and what it does, and take the example from the story that composes them |

- Say where each part came from: the story id, or the file and line.
- An example changed to fit the question says "adapted from" its story.
- Only what was read. Never a prop, a value or a default from memory or
  from how a similar library works.
- The docs and the source disagree: the source wins; say that they
  disagree.
- A missing description, a prop with no doc comment, a state with no
  story: a gap, said in one line, never filled with a guess.

## 3. Before building UI

1. List the components and search by what the thing does, not only by its
   name: a "badge" may exist as `Tag`, a "modal" as `Dialog`. The answer
   lists the search terms used.
2. Read the description of every candidate before choosing. Name the ones
   set aside, and why.

| Found | Answer |
| --- | --- |
| One fits | Use it, with its props and example. |
| Two fit, a general one and one made for the place (`Button` and `ToolbarButton`) | Read the props of both; prefer the one made for the place. |
| One almost fits | Say what is missing (a variant, a prop, a part) and ask whether to extend it. Never a second component beside it. |
| None fits | Say so before a new one is built. |

Never offered for reuse: a component tagged `deprecated`, one with
`@deprecated` in its doc comment, or one kept out of the manifest
(`!manifest`).

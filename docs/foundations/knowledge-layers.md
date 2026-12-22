---
title: Knowledge Layers
kind: foundation
description: "Which layer of the harness holds what (docs, AGENTS.md, skills, agents, tools, hooks, references), where a normative rule is defined, which layer wins a conflict and how docs are found. Read before writing or changing a doc, skill, agent, hook or MCP tool."
version: 1.4.0
origin: tc96-claude
local-changes: []
defines: KNOW
aliases:
  - RAG
  - knowledge base
  - source of truth
---

# Knowledge Layers

## Contents

1. Why this foundation exists
2. The layers
3. Rules (`KNOW-*`)
4. Precedence
5. How knowledge is found
6. Known gaps
7. Sources

## 1. Why this foundation exists

The harness gives Claude knowledge from several places at once: the project's
`docs/`, `AGENTS.md`, skill bodies and their references, agent prompts, hook
messages and the plugin's reference material. Claude Code concatenates
instruction files; it has no precedence order between them, and when two give
different guidance for the same behavior "Claude may pick one arbitrarily"
(Claude Code memory docs). A rule written in two places is therefore a rule
that may not be followed. This foundation fixes one home for every rule and one
order for everything else.

## 2. The layers

| Layer | Its job | Defines rules | Lives in |
| --- | --- | --- | --- |
| Foundation | The rules and reasons of one discipline | Yes | origin: `plugins/tc96/docs/foundations/`; projection: a project's `docs/foundations/` |
| Stack guide | What one tool is, what it owns, how it is set up and where its API is looked up | Only for a tool no skill applies (`KNOW-14`) | origin: `plugins/tc96/docs/stack/<language>/<tool>.md`, or `stack/<platform>/<tool>.md` for a tool with no language (`KNOW-14`), or `plugins/tc96/docs/stack/<tool>/` for a tool not yet in that shape; projection: the same path under a project's `docs/stack/` |
| Map | Where one project applies a rule | No | a project's `ARCHITECTURE.md` and `docs/*.md`; here, `templates/` |
| Index | Where each thing is, and the precedence | No | `AGENTS.md` (`CLAUDE.md` only imports it) |
| Skill | How to do one task, and the rules of the tool it applies | Yes, in its `SKILL.md` body, for the prefixes it owns (`KNOW-01`) | `plugins/tc96/skills/` |
| Agent | Who does a task and what it returns | No: cites rule IDs | `plugins/tc96/agents/`, `home/agents/` |
| Tool (MCP) | A contract between the agent and a system | No | `plugins/tc96/.mcp.json` and its servers |
| Hook | Makes a rule happen every time | No: enforces a rule ID | `plugins/tc96/hooks/` |
| Reference | External material (a library, a spec) | No | the plugin's reference folders |

This document is the one exception to the table: it is about this repository's
own folders, so it lives in `docs/foundations/` and has no projection.

## 3. Rules (`KNOW-*`)

- **`KNOW-01`** A normative rule is defined once, under a stable ID
  (`PREFIX-NN`), in one of three homes. Each home declares the prefixes it
  defines in its frontmatter as `defines:`.
  - A foundation: a discipline the project owns (`ARCH`, `DF`, `SCH`, `DOC`).
  - A skill: the rules of the tool it applies, in the body of its `SKILL.md`
    (`ZOD-SCHEMA`), so they are in context whenever it runs. A prefix has one
    owner skill; another skill that needs it cites the ID and reads the owner's
    line. A rule only one skill applies and no tool covers may sit in its
    `references/rules.md` (`CI`).
  - A stack guide: the rules of a tool no skill applies yet (`REACT-BP`,
    `DRZ-MIG`), in the plugin's `docs/stack/` or a project's `docs/stack/`.

  Every other file cites the ID. An index such as `id-map.md` routes an ID to
  its definition and never copies the rule text.
- **`KNOW-02`** Inside a project, the project's projection is the source of a
  rule. A skill reads `docs/<path>` in the project and reads the same path
  under the plugin's `docs/` only when the project has no such file.
- **`KNOW-03`** A skill or agent lists the prefixes it cites in its frontmatter
  as `rules:`, each with a major version range (`ARCH@^1`). Its first step reads
  those docs from the project. A skill that owns a prefix (`KNOW-01`) lists it
  in `defines:` and carries a `version:` that those ranges name.
- **`KNOW-04`** When the project's foundation has another major version, or its
  `local-changes` touches a rule the skill applies, the skill follows the
  project and reports the divergence. It never applies the plugin's origin silently.
- **`KNOW-05`** A conflict is removed, not arbitrated: the change that makes two
  layers disagree also fixes the one that loses under § 4, in the same commit.
- **`KNOW-06`** What must happen every time is a hook or a permission, not an
  instruction. Each hook names the rule ID it enforces, and its blocking message
  follows `WRITE-10`.
- **`KNOW-07`** The index layer points to knowledge and never copies it.
  `AGENTS.md` and `CLAUDE.md` stay under 200 lines.
- **`KNOW-08`** An agent starts with an empty context. Its description and brief
  name the docs and rule IDs it must read, and the condensed result it returns.
- **`KNOW-09`** An MCP tool is shaped by workflow, not by endpoint; is named
  `service_resource_action`; answers concisely by default; and its errors say
  how to fix the call.
- **`KNOW-10`** Reference material, the external material in the reference
  folders and not the stack guides, is never normative. A rule taken from it is
  written into a foundation or a stack guide, with the reference as its source.
- **`KNOW-11`** `bin/validate.sh` fails when a skill, agent or hook cites a rule
  ID that none of the homes of `KNOW-01` defines. Status: enforced by `bin/validate.sh`.
- **`KNOW-12`** A doc has one tracked position in this repository: its origin
  under `plugins/tc96/docs/`. A project's `docs/foundations/` and `docs/stack/`
  are projections, written by `bin/new-project.sh` from the paths listed in
  `templates/base/knowledge.txt`, byte-identical to the origin on the day they
  are written. `templates/` holds maps only. Status: enforced by `bin/validate.sh`.
- **`KNOW-13`** The plugin's `docs/` and a project's `docs/` share one layout,
  so a relative link and a file name are the same in both. An origin links only
  to files under `plugins/tc96/docs/` or to public pages.
- **`KNOW-14`** A stack guide is one file per tool, `docs/stack/<language>/<tool>.md`,
  or `docs/stack/<platform>/<tool>.md` for a tool that belongs to a platform and
  not to a language (`stack/github/actions.md`),
  with: definition, responsibility (what the tool owns and what it does not),
  version line, setup, where to look up the API (official docs, the tool's
  MCP server), and where its rules are. Its rules live in the skill
  that applies the tool (`KNOW-01`); the guide holds them only while no skill
  does. A rule enters, wherever it lives, only when it is a project decision, a
  trap that is silent or shows only with real data or load, or a rule a hook
  enforces; correct use of the library is left to the official docs
  (`KNOW-10`). Neither holds an API reference.

## 4. Precedence

When two sources still disagree, the higher one wins:

1. The person, in the chat.
2. Hooks and permissions: they are mechanical, Claude does not choose.
3. The project's foundation, on what it defines, local changes included.
4. The project's stack guides, maps, capability docs and specs: the more
   specific wins (`DOC-*` § 3 of the project's `docs/README.md`).
5. A skill or agent procedure, the plugin's stack guides and skill rule
   catalogs.
6. Reference material and the plugin's origin of a foundation.

The project's `AGENTS.md` states this order; it is the only place outside this
foundation that repeats it.

## 5. How knowledge is found

- A corpus that fits in context does not need a vector index. Anthropic's
  guidance is to put a knowledge base under about 200,000 tokens in the prompt,
  with prompt caching, and to use retrieval only above that.
- Claude Code finds docs by agentic search: `CLAUDE.md` loads up front, the rest
  is read just in time with glob and grep (Anthropic, context engineering).
- Measured on 2026-12-19: a consumer project's `docs/` is about 440 KB, the
  plugin's 57 `SKILL.md` files about 400 KB, the plugin's reference folder
  about 2 MB. Inference: about 110 k, 100 k and 500 k tokens, at 4 characters
  per token. No single read needs all of it, so search is enough.
- Therefore docs are written to be found by search: the rules in
  [writing.md](../../plugins/tc96/docs/foundations/writing.md) (stable IDs, self-contained sections, one term per
  concept, frontmatter `description`).
- If a corpus ever outgrows context and gets an index, chunks carry their own
  context: Anthropic's contextual retrieval prepends 50–100 tokens of
  chunk-specific context before embedding and BM25 indexing, which cut
  top-20 retrieval failures by 35% (embeddings), 49% (plus BM25) and 67% (plus
  reranking).

## 6. Known gaps

Found on 2026-12-19 in the tc96 plugin source; each is fixed by the change that
applies this foundation to the plugin.

- The `feature-architecture` skill names the plugin's origin of Feature
  Architecture its "single source of truth" (`docs:` frontmatter), while each
  project owns a projection that may change. Breaks `KNOW-02` and `KNOW-03`.
- The plugin's reference folder is in Portuguese while docs and skills are in
  English. Breaks `WRITE-12`.
- The plugin defines some rules twice (summary docs repeat their leaves, two
  skills share one catalog), and its skills cite IDs no file defines. Breaks
  `KNOW-01`. The lists are in
  [the pending review](../reviews/2026-12-19-knowledge-layers.md).

## 7. Sources

- [Claude Code: memory](https://code.claude.com/docs/en/memory): load order,
  no precedence between files, 200-line target, CLAUDE.md is context and not
  enforced configuration.
- [Claude Code: hooks](https://code.claude.com/docs/en/hooks-guide): hooks are
  deterministic; exit code 2 blocks and its stderr reaches Claude.
- [Claude Code: sub-agents](https://code.claude.com/docs/en/sub-agents):
  fresh context; delegation by `description`.
- [Skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices).
- [Writing effective tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents).
- [Effective context engineering for AI agents](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents).
- [Contextual Retrieval](https://www.anthropic.com/news/contextual-retrieval).

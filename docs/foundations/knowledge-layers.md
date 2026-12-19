---
title: Knowledge Layers
kind: foundation
description: "Which layer of the harness holds what (docs, AGENTS.md, skills, agents, tools, hooks, references), where a normative rule is defined, which layer wins a conflict and how docs are found. Read before writing or changing a doc, skill, agent, hook or MCP tool."
version: 1.0.0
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
| Knowledge | What the project decided and why | Yes: foundations, for the disciplines the project owns | `docs/` of the project; `docs/foundations/` of this repository for the harness |
| Index | Where each thing is, and the precedence | No | `AGENTS.md` (`CLAUDE.md` only imports it) |
| Tool guide | The rules of one tool | Yes, for that tool's prefixes | `plugins/tc96/docs/<tool>/`; a project's `docs/stack/<tool>/` |
| Skill | How to do one task | Only in its rules catalog (`references/rules.md`), see `KNOW-01` | `plugins/tc96/skills/` |
| Agent | Who does a task and what it returns | No: cites rule IDs | `plugins/tc96/agents/`, `home/agents/` |
| Tool (MCP) | A contract between the agent and a system | No | `plugins/tc96/.mcp.json` and its servers |
| Hook | Makes a rule happen every time | No: enforces a rule ID | `plugins/tc96/hooks/` |
| Reference | External material (a library, a spec) | No | the plugin's reference folders |

## 3. Rules (`KNOW-*`)

- **`KNOW-01`** A normative rule is defined once, under a stable ID
  (`PREFIX-NN`), in one of three homes. Each home declares the prefixes it
  defines in its frontmatter as `defines:`.
  - A foundation: a discipline the project owns (`ARCH`, `DF`, `SCH`, `DOC`).
  - A tool guide: the rules of one tool (`REACT-BP`, `TSR-NAV`), in the plugin's
    `docs/<tool>/` or a project's `docs/stack/<tool>/`.
  - A skill's rules catalog, `references/rules.md`: only a rule that this skill
    alone applies and no tool guide covers (`CI`).

  Every other file cites the ID. An index such as `id-map.md` routes an ID to
  its definition and never copies the rule text.
- **`KNOW-02`** Inside a project, the project's own foundation is the source of
  a rule. The plugin's copy of a foundation is read only when the project has
  none. A project's own guide in `docs/stack/` wins over the plugin's tool guide
  for the same prefix.
- **`KNOW-03`** A skill or agent lists the prefixes it cites in its frontmatter
  as `rules:`, each with a major version range (`ARCH@^1`). Its first step reads
  those docs from the project. `defines:` is only for the catalog case of
  `KNOW-01`.
- **`KNOW-04`** When the project's foundation has another major version, or its
  `local-changes` touches a rule the skill applies, the skill follows the
  project and reports the divergence. It never applies its own copy silently.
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
  folders and not the tool guides, is never normative. A rule taken from it is
  written into a foundation or a tool guide, with the reference as its source.
- **`KNOW-11`** `bin/validate.sh` fails when a skill, agent or hook cites a rule
  ID that none of the homes of `KNOW-01` defines. Status: enforced by `bin/validate.sh`.

## 4. Precedence

When two sources still disagree, the higher one wins:

1. The person, in the chat.
2. Hooks and permissions: they are mechanical, Claude does not choose.
3. The project's foundation, on what it defines, local changes included.
4. The project's stack guides, maps, capability docs and specs: the more
   specific wins (`DOC-*` § 3 of the project's `documentation.md`).
5. A skill or agent procedure, the plugin's tool guides and skill rule
   catalogs.
6. Reference material and the plugin's copy of a foundation.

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
  [writing.md](writing.md) (stable IDs, self-contained sections, one term per
  concept, frontmatter `description`).
- If a corpus ever outgrows context and gets an index, chunks carry their own
  context: Anthropic's contextual retrieval prepends 50–100 tokens of
  chunk-specific context before embedding and BM25 indexing, which cut
  top-20 retrieval failures by 35% (embeddings), 49% (plus BM25) and 67% (plus
  reranking).

## 6. Known gaps

Found on 2026-12-19 in the tc96 plugin source; each is fixed by the change that
applies this foundation to the plugin.

- The `feature-architecture` skill names the plugin's copy of Feature
  Architecture its "single source of truth" (`docs:` frontmatter), while each
  project now owns a copy that may change. Breaks `KNOW-02` and `KNOW-03`.
- The `skill-creator` rules allow a skill to link only to `plugins/tc96/docs/`,
  so a skill cannot point to the project's foundation. Breaks `KNOW-02`.
- The plugin's reference folder is in Portuguese while docs and skills are in
  English. Breaks `WRITE-12`.
- The plugin defines some rules twice (summary docs repeat their leaves, two
  skills share one catalog). Breaks `KNOW-01`. The list, and the decision to keep
  the plugin's skills and rules out of this repository for now, are in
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

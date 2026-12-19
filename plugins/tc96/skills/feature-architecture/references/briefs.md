# Agent briefs

An agent knows only the brief you give it, so paste each brief whole and fill in the `<…>` parts. Do not add what you expect it to find: a hint becomes the answer. The repository's `AGENTS.md` decides the models when it names them. The table below is the default.

| Agent | Type | Model, effort | Why this tier | Sees | Never sees |
| --- | --- | --- | --- | --- | --- |
| inventory | `Explore` | haiku, low | listing folders and imports is mechanical | one scale's root | the note, any finding |
| judge | `general-purpose` | sonnet, medium | comparing a tree with written rules | the inventory, the note's rows | your findings |
| challenger | `general-purpose` | opus, high | trying to disprove a claim needs the strongest reader | the merged findings, the code | who wrote them, or why |

## 1. Inventory

```
Read-only. In <repo path>, scale <monorepo | apps/<name>>:
1. Print the folder tree under <root> to depth 4 (depth 2 under any features/ folder), skipping node_modules, dist, build, .turbo and coverage.
2. List the capability keys: the folder names under packages/core/, packages/infra/*/src/, and every apps/*/src/features/ (or modules/).
3. List every door: each package.json "exports" map, and each index.ts directly under a feature or capability folder.
4. List the imports that cross a unit: an import of another workspace package, or a relative path that leaves its feature folder. Give file:line and the specifier.
Answer in four sections with those titles. Report facts only, with no judgment.
```

## 2. Judge

```
Read-only. Judge the folder architecture of one scale of a repository against written rules.
Inventory: <the inventory of this scale>
Rules: <the rows of Feature Architecture §§ 11 and 12 that apply to this scale, and the governing tree of § 17>
Names the repository chose, which override the rules: <from AGENTS.md / docs/ARCHITECTURE.md, or "none">
Where the inventory is not enough, read the code yourself. Return one line per finding:
<ID> | <severity from the rule's row> | <file or folder:line> | <what is there, in one sentence>
Then one line for each rule you could not check, saying what was missing. Do not propose fixes.
```

## 3. Challenger

```
Read-only. Each line below is a claim about the repository at <repo path>. Try to prove each one false by reading the code.
<the merged findings>
For each line answer kept, dropped or unverified, then the file:line that decides it and one sentence. Drop a claim only with evidence. A claim you cannot check is unverified.
```

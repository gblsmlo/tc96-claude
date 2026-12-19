#!/usr/bin/env python3
"""Check one epic folder written by the spec-planning skill.

Usage: check_specs.py [--epic-only] <epic folder>
Exit 0: no finding. Exit 1: findings. Exit 2: wrong arguments, or a file
of the epic cannot be read. Reads only; needs Python 3.8 or later.
"""

import re
import sys
from pathlib import Path

EPIC_SECTIONS = ("Outcome", "Capabilities", "Requirements", "Out of scope", "Documents", "Story map")
DOCUMENTS = ("design.md", "data-model.md", "schema.md", "rls-policies.md", "migration.md")
# What a decision of each document must hold (rules.md § 5): labelled lines, and the columns of its table.
DECISION_FORM = {
    "data-model.md": (("Relations", "States", "Written by"), ("field", "type", "required")),
    "schema.md": (("Keys", "Indexes", "Constraints"), ("column", "type", "null")),
    "rls-policies.md": (("Guards", "Test"), ("action", "who", "condition")),
    "migration.md": (("Steps", "Backfill", "Lock", "Rollback"), ()),
    "design.md": (("Kind", "Used by"), ()),
}
DESIGN_KINDS = ("endpoint", "event", "limit", "screen", "flow", "other")
STEP = re.compile(r"^\s*\d+\.\s")
DOC_STATUS = {"draft", "planned", "active", "shipped", "dropped"}
REQUIREMENT_STATUS = {"proposed", "accepted", "declined"}
ORIGINS = {"market", "own"}
DECISION_STATUS = {"proposed", "accepted", "dropped"}

DECISION_ID = re.compile(r"\bD-\d+\b")
STORY_ID = re.compile(r"\bS-\d+\b")
REQUIREMENT_ID = re.compile(r"\bR-\d+\b")
CRITERION_ID = re.compile(r"\bAC-\d+\b")
TASK_ID = re.compile(r"\bT-\d+\b")
SUPERSEDED = re.compile(r"^superseded by D-\d+$")
CRITERION = re.compile(r"^\s*[-*]\s+AC-(\d+)\s*:")
DECISION_HEADING = re.compile(r"^### (D-\d+)\b")
BULLET = re.compile(r"^\s*[-*]\s+\S")
PLACEHOLDER = re.compile(r"<[A-Za-z][^<>\n]*>")
TABLE_RULE = re.compile(r"^\|[\s:|-]+\|$")
STORY_FOLDER = re.compile(r"^(S-\d+)-[a-z0-9-]+$")


class Doc:
    def __init__(self, path):
        self.path = path
        self.lines = path.read_text(encoding="utf-8").splitlines()
        self.fields = {}
        self.sections = {}
        current = None
        fenced = False
        for number, text in enumerate(self.lines, 1):
            if text.lstrip().startswith("```"):
                fenced = not fenced
            if not fenced and text.startswith("## "):
                current = text[3:].strip()
                self.sections[current] = (number, [])
                continue
            if current is None:
                for part in text.split("·"):
                    match = re.match(r"^\s*([A-Za-z ]+):\s*(.*?)\s*$", part)
                    if match:
                        self.fields.setdefault(match.group(1).strip(), (number, match.group(2)))
            else:
                self.sections[current][1].append((number, text))

    def field(self, name):
        return self.fields.get(name, (1, ""))

    def body(self, name):
        return self.sections.get(name, (1, []))[1]

    def heading_line(self, name):
        return self.sections.get(name, (1, []))[0]

    def rows(self, name):
        """Table rows of a section as (line, {column: cell})."""
        header = None
        found = []
        for number, text in self.body(name):
            stripped = text.strip()
            if not stripped.startswith("|") or TABLE_RULE.match(stripped):
                continue
            cells = [cell.strip() for cell in stripped.strip("|").split("|")]
            if header is None:
                header = [cell.lower() for cell in cells]
                continue
            found.append((number, dict(zip(header, cells))))
        return found

    def decisions(self):
        """Decisions of the document as {id: (line, status)}; repeats are returned too."""
        found = []
        for index, text in enumerate(self.lines):
            match = DECISION_HEADING.match(text)
            if not match:
                continue
            status = ""
            for following in self.lines[index + 1:index + 4]:
                if following.startswith("Status:"):
                    status = following[len("Status:"):].strip()
                    break
            found.append((match.group(1), index + 1, status))
        return found

    def decision_blocks(self):
        """Lines of each decision as {id: (line, [(number, text)])}; the first definition of an ID wins."""
        found = {}
        current = None
        for number, text in enumerate(self.lines, 1):
            match = DECISION_HEADING.match(text)
            if match:
                current = match.group(1) if match.group(1) not in found else None
                if current:
                    found[current] = (number, [])
            elif text.startswith("## "):
                current = None
            elif current:
                found[current][1].append((number, text))
        return found

    def used_by(self):
        """Stories each decision names in its 'Used by:' line, as {id: (line, {story})}."""
        found = {}
        current = None
        for number, text in enumerate(self.lines, 1):
            match = DECISION_HEADING.match(text)
            if match:
                current = match.group(1)
            elif text.startswith("## "):
                current = None
            elif current and text.startswith("Used by:"):
                found.setdefault(current, (number, set(STORY_ID.findall(text))))
        return found


def main(argv):
    args = argv[1:]
    epic_only = "--epic-only" in args
    args = [arg for arg in args if arg != "--epic-only"]
    if len(args) != 1 or args[0].startswith("-"):
        print("usage: check_specs.py [--epic-only] <epic folder>", file=sys.stderr)
        return 2
    root = Path(args[0])
    epic_path = root / "epic.md"
    if not epic_path.is_file():
        print(f"{epic_path}: cannot be read", file=sys.stderr)
        return 2

    findings = []
    warnings = []
    read = []

    def finding(path, line, code, message):
        findings.append(f"{path}:{line}: {code} {message}")

    epic = Doc(epic_path)
    read.append(epic)
    for name in EPIC_SECTIONS:
        if name not in epic.sections:
            finding(epic_path, 1, "SP-01", f"section '## {name}' is missing")
    line, epic_status = epic.field("Status")
    if epic_status not in DOC_STATUS:
        finding(epic_path, line, "SP-11", f"epic status '{epic_status}' is not valid")
    if "Out of scope" in epic.sections and not any(BULLET.match(t) for _, t in epic.body("Out of scope")):
        finding(epic_path, epic.heading_line("Out of scope"), "SP-09", "'## Out of scope' has no bullet")

    # Requirements
    requirements = {}
    seen_own = False
    for line, row in epic.rows("Requirements"):
        match = REQUIREMENT_ID.search(row.get("id", ""))
        if not match:
            continue
        key = match.group(0)
        origin, status = row.get("origin", ""), row.get("status", "")
        requirements[key] = status
        if origin not in ORIGINS:
            finding(epic_path, line, "SP-11", f"{key} origin '{origin}' is not valid")
        if status not in REQUIREMENT_STATUS:
            finding(epic_path, line, "SP-11", f"{key} status '{status}' is not valid")
        if row.get("in briefing", "").lower() not in ("yes", "answer") and origin != "market":
            finding(epic_path, line, "SP-15", f"{key} is not in the briefing and its origin is '{origin}'")
        if origin == "market" and row.get("source", "") in ("", "—", "-"):
            finding(epic_path, line, "SP-15", f"{key} is 'market' and has no source")
        if origin == "own":
            seen_own = True
        elif origin == "market" and seen_own:
            finding(epic_path, line, "SP-15", f"{key} is 'market' and comes after an 'own' row")
        if status == "proposed" and epic_status == "planned":
            finding(epic_path, line, "SP-10", f"the epic is 'planned' and {key} is 'proposed'")

    # Documents and their decisions
    listed = {}
    for line, row in epic.rows("Documents"):
        listed[row.get("document", "").strip("`")] = (line, row.get("written", "").lower())
    decisions = {}
    used_by = {}
    for name in DOCUMENTS:
        path = root / name
        heading = epic.heading_line("Documents")
        if name not in listed:
            finding(epic_path, heading, "SP-02", f"{name} has no row in '## Documents'")
        elif listed[name][1] == "yes" and not path.is_file():
            finding(epic_path, listed[name][0], "SP-02", f"{name} is marked 'yes' and does not exist")
        elif listed[name][1] != "yes" and path.is_file():
            finding(epic_path, listed[name][0], "SP-02", f"{name} exists and is not marked 'yes'")
        if not path.is_file():
            continue
        doc = Doc(path)
        read.append(doc)
        line, status = doc.field("Status")
        if status not in DOC_STATUS:
            finding(path, line, "SP-11", f"status '{status}' is not valid")
        labels, columns = DECISION_FORM[name]
        for key, (line, block) in doc.decision_blocks().items():
            texts = [text.strip() for _, text in block]
            if "Status: dropped" in texts:
                continue

            def value(label):
                for index, text in enumerate(texts):
                    if text.startswith(label + ":"):
                        rest = text[len(label) + 1:].strip()
                        following = next((later for later in texts[index + 1:] if later), "")
                        return rest or following
                return None

            for label in labels + ("Rejected",):
                held = value(label)
                if held is None:
                    finding(path, line, "SP-17", f"{key} has no '{label}:' line")
                elif not held or held.startswith("#") or re.match(r"^[A-Z][A-Za-z ]+:", held):
                    finding(path, line, "SP-17", f"{key} has nothing after '{label}:'")
            if columns:
                rows = [[cell.strip() for cell in text.strip("|").split("|")]
                        for text in texts if text.startswith("|") and not TABLE_RULE.match(text)]
                header = [cell.lower() for cell in rows[0]] if rows else []
                if not all(column in header for column in columns):
                    finding(path, line, "SP-17", f"{key} has no table with the columns {', '.join(columns)}")
                elif len(rows) < 2:
                    finding(path, line, "SP-17", f"{key} has a table with no row")
                elif any(not cell for row in rows[1:] for cell in row):
                    finding(path, line, "SP-17", f"{key} has a table with an empty cell")
            if name == "design.md" and (value("Kind") or "").split(" ")[0].strip("`.,") not in DESIGN_KINDS and value("Kind"):
                finding(path, line, "SP-17", f"{key} 'Kind:' is not one of {', '.join(DESIGN_KINDS)}")
            if name == "migration.md":
                steps = [text for text in texts if STEP.match(text)]
                if not steps:
                    finding(path, line, "SP-17", f"{key} has no numbered step")
                for step in steps:
                    if "reversible" not in step and "one-way" not in step:
                        finding(path, line, "SP-17", f"{key} has a step that is neither 'reversible' nor 'one-way'")
        for key, (line, stories) in doc.used_by().items():
            used_by.setdefault(key, (path, line, stories))
        for key, line, status in doc.decisions():
            if key in decisions:
                finding(path, line, "SP-05", f"{key} is already defined in {decisions[key][0].name}")
                continue
            decisions[key] = (path, status)
            if status not in DECISION_STATUS and not SUPERSEDED.match(status):
                finding(path, line, "SP-11", f"{key} status '{status}' is not valid")
            if status == "proposed" and epic_status == "planned":
                finding(path, line, "SP-10", f"the epic is 'planned' and {key} is 'proposed'")

    # Story map
    story_rows = {}
    for line, row in epic.rows("Story map"):
        match = STORY_ID.search(row.get("id", ""))
        if match:
            story_rows[match.group(0)] = (line, row)
    covered = set()
    depends = {}
    for key, (line, row) in story_rows.items():
        status = row.get("status", "")
        if status not in DOC_STATUS:
            finding(epic_path, line, "SP-11", f"{key} status '{status}' is not valid")
        for requirement in REQUIREMENT_ID.findall(row.get("covers", "")):
            # 'proposed' is allowed: the map is sliced before the person's yes (SKILL.md steps 5 and 7).
            if requirement not in requirements:
                finding(epic_path, line, "SP-07", f"{key} covers {requirement}, which is not in '## Requirements'")
            elif requirements[requirement] not in ("accepted", "proposed"):
                finding(epic_path, line, "SP-07", f"{key} covers {requirement}, which is '{requirements[requirement]}'")
            covered.add(requirement)
        depends[key] = set(STORY_ID.findall(row.get("depends on", "")))
        for other in sorted(depends[key] - set(story_rows)):
            finding(epic_path, line, "SP-12", f"{key} depends on {other}, which is not in the story map")
    for requirement, status in requirements.items():
        if status == "accepted" and requirement not in covered:
            finding(epic_path, epic.heading_line("Story map"), "SP-07", f"{requirement} is covered by no story")

    for key, (path, line, stories) in used_by.items():
        for story in sorted(stories - set(story_rows)):
            finding(path, line, "SP-16", f"{key} is used by {story}, which is not in the story map")

    state = {}

    def visit(key, trail):
        if state.get(key) == "done":
            return
        if state.get(key) == "open":
            cycle = " -> ".join(trail[trail.index(key):] + [key])
            finding(epic_path, story_rows[key][0], "SP-12", f"dependency cycle: {cycle}")
            return
        state[key] = "open"
        for other in sorted(depends.get(key, ())):
            if other in story_rows:
                visit(other, trail + [key])
        state[key] = "done"

    for key in story_rows:
        visit(key, [])

    # Story folders
    if not epic_only:
        folders = {}
        stories_root = root / "stories"
        for path in sorted(stories_root.glob("*")) if stories_root.is_dir() else []:
            match = STORY_FOLDER.match(path.name)
            if match and path.is_dir():
                folders[match.group(1)] = path
            else:
                finding(path, 1, "SP-13", "is not a folder named '<ID>-<slug>'")
        for key, (line, _) in story_rows.items():
            if key not in folders or not (folders[key] / "spec.md").is_file():
                finding(epic_path, line, "SP-03", f"{key} is in the story map and has no spec.md")
        for key, folder in folders.items():
            spec_path = folder / "spec.md"
            if key not in story_rows:
                finding(folder, 1, "SP-03", f"{key} has a folder and no row in the story map")
            if not spec_path.is_file():
                continue
            spec = Doc(spec_path)
            read.append(spec)
            line, status = spec.field("Status")
            if status not in DOC_STATUS:
                finding(spec_path, line, "SP-11", f"story status '{status}' is not valid")
            if key in story_rows:
                row = story_rows[key][1]
                if row.get("status", "") != status:
                    finding(spec_path, line, "SP-04", f"status is '{status}' and the story map says '{row.get('status', '')}'")
                for name, pattern in (("Depends on", STORY_ID), ("Covers", REQUIREMENT_ID)):
                    field_line, value = spec.field(name)
                    if set(pattern.findall(value)) != set(pattern.findall(row.get(name.lower(), ""))):
                        finding(spec_path, field_line, "SP-04", f"'{name}' differs from the story map")

            cited_here = set()
            for number, text in spec.body("Decisions cited"):
                for cited in DECISION_ID.findall(text):
                    cited_here.add(cited)
                    if cited in used_by and key not in used_by[cited][2]:
                        finding(spec_path, number, "SP-16", f"cites {cited}, whose 'Used by:' does not name {key}")
                    if cited not in decisions:
                        finding(spec_path, number, "SP-05", f"cites {cited}, which no document defines")
                    elif status == "planned" and decisions[cited][1] != "accepted":
                        finding(spec_path, number, "SP-06", f"is 'planned' and cites {cited}, which is '{decisions[cited][1]}'")

            for number, text in enumerate(spec.lines, 1):
                for named in sorted(set(DECISION_ID.findall(text)) - cited_here):
                    finding(spec_path, number, "SP-05", f"names {named}, which is not under '## Decisions cited'")

            numbers = [int(m.group(1)) for _, text in spec.body("Acceptance criteria") if (m := CRITERION.match(text))]
            heading = spec.heading_line("Acceptance criteria")
            if not numbers:
                finding(spec_path, heading, "SP-08", "has no 'AC-<n>:' line")
            for number in sorted({n for n in numbers if numbers.count(n) > 1}):
                finding(spec_path, heading, "SP-08", f"AC-{number} appears more than once")

            if "Out of scope" not in spec.sections:
                finding(spec_path, 1, "SP-09", "section '## Out of scope' is missing")
            elif not any(BULLET.match(text) for _, text in spec.body("Out of scope")):
                finding(spec_path, spec.heading_line("Out of scope"), "SP-09", "'## Out of scope' has no bullet")

            if status == "planned":
                for number, text in spec.body("Open questions"):
                    if BULLET.match(text):
                        finding(spec_path, number, "SP-10", "is 'planned' and has an open question")

            tasks_path = folder / "tasks.md"
            if not tasks_path.is_file():
                if status == "planned":
                    finding(spec_path, line, "SP-14", "is 'planned' and has no tasks.md")
                continue
            tasks = Doc(tasks_path)
            read.append(tasks)
            if not tasks.field("Model")[1]:
                finding(tasks_path, 1, "SP-14", "has no 'Model:' line")
            criteria = {f"AC-{n}" for n in numbers}
            served = set()
            for number, row in tasks.rows("Tasks"):
                if not TASK_ID.search(row.get("id", "")):
                    continue
                for criterion in CRITERION_ID.findall(row.get("serves", "")):
                    served.add(criterion)
                    if criterion not in criteria:
                        finding(tasks_path, number, "SP-14", f"serves {criterion}, which the spec does not have")
            for criterion in sorted(criteria - served, key=lambda c: int(c[3:])):
                finding(tasks_path, tasks.heading_line("Tasks"), "SP-14", f"{criterion} has no task")

    for doc in read:
        fenced = False
        for number, text in enumerate(doc.lines, 1):
            if text.lstrip().startswith("```"):
                fenced = not fenced
                continue
            if fenced:
                continue
            match = PLACEHOLDER.search(re.sub(r"`[^`]*`", "", text))
            if match:
                warnings.append(f"{doc.path}:{number}: SP-W1 placeholder left: {match.group(0)}")

    for line in findings + warnings:
        print(line)
    print(f"{len(findings)} findings, {len(warnings)} warnings")
    return 1 if findings else 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv))
    except (OSError, UnicodeDecodeError) as error:
        print(f"cannot be read: {error}", file=sys.stderr)
        sys.exit(2)

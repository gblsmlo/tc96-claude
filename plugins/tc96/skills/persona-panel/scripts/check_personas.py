#!/usr/bin/env python3
"""Checks the persona agents of a folder: isolation, sources and fact numbering."""
import re
import sys
from pathlib import Path

ALLOWED_TOOLS = {"WebSearch", "WebFetch"}
MIN_SOURCES = 4
SECTIONS = ("## Who I am", "## What I know", "## What my sources do not cover", "## How I talk")


def problems(path, panel):
    text = path.read_text(encoding="utf-8")
    parts = text.split("---\n", 2)
    if len(parts) < 3:
        return ["no frontmatter"]
    fields = dict(re.findall(r"^([A-Za-z]+):[ ]*(.*)$", parts[1], re.M))
    body = parts[2]
    found = []
    if fields.get("name") != path.stem:
        found.append("name differs from the file name")
    tools = {t.strip() for t in fields.get("tools", "").split(",") if t.strip()}
    if not tools:
        found.append("no tools line: the agent inherits file access")
    elif tools - ALLOWED_TOOLS:
        found.append("tools can reach the research: " + ", ".join(sorted(tools - ALLOWED_TOOLS)))
    if fields.get("omitClaudeMd") != "true":
        found.append("omitClaudeMd is not true")
    if "persona-panel" not in fields.get("skills", ""):
        found.append("does not load persona-panel")
    if "memory" in fields:
        found.append("has memory: one answer leaks into the next")
    found += [f"missing section: {s}" for s in SECTIONS if s not in body]
    rows = re.findall(r"^\| (F\d+) \|(.*)\|$", body, re.M)
    ids = [r[0] for r in rows]
    if ids != [f"F{i}" for i in range(1, len(ids) + 1)]:
        found.append("facts are not numbered F1..Fn")
    found += [f"{i} has no link" for i, row in rows if "](https://" not in row]
    urls = {u for _, row in rows for u in re.findall(r"\]\((https://[^)\s]+)\)", row)}
    if len(urls) < MIN_SOURCES:
        found.append(f"{len(urls)} distinct sources, needs {MIN_SOURCES}")
    cited = set(re.findall(r"\[(F\d+)\]", body))
    found += [f"cites {i}, not in the table" for i in sorted(cited - set(ids))]
    if f"`tc96:{path.stem}`" not in panel:
        found.append("not in the Personas table of persona-panel")
    return found


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: check_personas.py <agents folder>")
    files = sorted(Path(sys.argv[1]).glob("persona-*.md"))
    if not files:
        sys.exit(f"no persona-*.md in {sys.argv[1]}")
    panel = (Path(__file__).resolve().parent.parent / "SKILL.md").read_text(encoding="utf-8")
    failed = 0
    for path in files:
        for problem in problems(path, panel):
            failed += 1
            print(f"fail  {path.name}: {problem}")
    print(f"{len(files)} personas, {failed} problems")
    sys.exit(1 if failed else 0)


main()

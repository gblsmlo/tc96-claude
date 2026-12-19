#!/usr/bin/env python3
"""Check a tc96 skill folder against the mechanical rules of rules.md.

Usage: check_skill.py SKILL_DIR [...]

Prints one line per finding, `<file>:<line> — <rule> — <what>`:
  size        SKILL.md at 300 lines or more, a reference at 200 or more
  frontmatter name not the folder name, description missing or over 240
              characters, tags missing
  sections    `## References` and `## When this skill stops or hands over`
              missing or out of order, `## Links` not the last section
  link        a relative link whose file does not exist
  link-scope  a link outside `## References`, `## Links`, `## Sources`,
              `## Related` and code blocks that leaves plugins/tc96/docs/
  pointer     `<file>.md § <section>` or `[..](<file>.md) § <section>`
              naming no heading; a bare `§ <section>` is not checked
Not checked: the paragraph, steps and report of rules.md § SKILL.md
sections, and whether a pointer's target says what the pointer promises;
the fresh agent covers those.
Exit 0: clean. Exit 1: at least one finding. Exit 2: no argument, -h, or a
folder with no SKILL.md or not under a plugins/tc96/ folder.
"""
import os
import re
import sys

LINK = re.compile(r"(?<!!)\[[^\]]*\]\(([^)\s]+)\)")
POINTER = re.compile(r"(?<![\w(/.-])([\w./-]+\.md)`?\s+§§?\s+([^`|\n]+)")
LINK_POINTER = re.compile(r"\]\(([^)\s#]+\.md)(?:#[^)]*)?\)\s+§§?\s+([^`|\n]+)")
HEADING = re.compile(r"^(#{1,6})\s+(.*?)\s*$")
FENCE = re.compile(r"^\s*(```|~~~)")
LIST_SECTIONS = {"references", "links", "sources", "related"}
MAX_LINES = {"SKILL.md": 300}
MAX_REFERENCE_LINES = 200
MAX_DESCRIPTION = 240


def find_package_root(path):
    path = os.path.abspath(path)
    while path != os.path.dirname(path):
        if os.path.basename(path) == "tc96" and os.path.isdir(os.path.join(path, "skills")):
            return path
        path = os.path.dirname(path)
    return None


def strip_code_spans(text):
    return re.sub(r"`[^`]*`", lambda m: " " * len(m.group(0)), text)


def headings_of(path):
    result = []
    in_fence = False
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            match = HEADING.match(line) if not in_fence else None
            if match:
                result.append(match.group(2).replace("`", "").strip())
    return result


def words(text):
    return re.findall(r"[\w.()-]+", text.lower().replace("*", "").replace("`", ""))


def section_matches(target, headings):
    labels = re.match(r"^([A-Z]|\d+(?:\.\d+)*)(?:\s*-\s*(\d+))?(?=$|[\s.,;:)\]—→'])", target.strip())
    if labels:
        wanted = [labels.group(1)] + ([labels.group(2)] if labels.group(2) else [])
        return all(any(re.match(rf"^(?:§\s*)?{re.escape(n)}[.\s]", h) for h in headings) for n in wanted)
    asked = [w.strip(".,;:()") for w in words(target)]
    for heading in headings:
        title = [w.strip(".,;:()") for w in words(heading.lstrip("§ "))]
        shared = 0
        while shared < min(len(asked), len(title)) and asked[shared] == title[shared]:
            shared += 1
        if title and shared >= min(len(title), len(asked), 2):
            return True
    return False


def pointer_files(name, here, skill_dir, package):
    for base in (os.path.dirname(here), skill_dir, os.path.join(skill_dir, "references")):
        candidate = os.path.normpath(os.path.join(base, name))
        if os.path.isfile(candidate):
            return [candidate]
    basename = os.path.basename(name)
    return [os.path.join(root, basename) for root, _dirs, files in os.walk(package) if basename in files]


def check_frontmatter(path, folder, report):
    with open(path, encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    if not lines or lines[0].strip() != "---":
        report(path, 1, "frontmatter", "no frontmatter")
        return
    end = next((i for i in range(1, len(lines)) if lines[i].strip() == "---"), None)
    if end is None:
        report(path, 1, "frontmatter", "frontmatter not closed")
        return
    fields = {}
    for number, line in enumerate(lines[1:end], start=2):
        match = re.match(r"^(\w+):\s*(.*)$", line)
        if match:
            fields[match.group(1)] = (number, match.group(2).strip().strip("'\""))
    if fields.get("name", (1, ""))[1] != folder:
        report(path, fields.get("name", (1,))[0], "frontmatter", f"name is not `{folder}`")
    number, description = fields.get("description", (1, ""))
    if not description:
        report(path, number, "frontmatter", "description missing")
    elif len(description) > MAX_DESCRIPTION:
        report(path, number, "frontmatter", f"description has {len(description)} characters, max {MAX_DESCRIPTION}")
    if "tags" not in fields:
        report(path, 1, "frontmatter", "tags missing")


def check_sections(path, report):
    h2 = [(n, h) for n, h in enumerate_headings(path) if h[0] == 2]
    titles = [t for _n, (_l, t) in h2]
    first_line = h2[0][0] if h2 else 1
    for needed in ("References", "When this skill stops or hands over"):
        if needed not in titles:
            report(path, first_line, "sections", f"`## {needed}` missing")
    if "References" in titles and "When this skill stops or hands over" in titles:
        if titles.index("References") > titles.index("When this skill stops or hands over"):
            report(path, first_line, "sections", "`## References` must come before `## When this skill stops or hands over`")
    if "Links" in titles and titles[-1] != "Links":
        report(path, h2[titles.index("Links")][0], "sections", "`## Links` is not the last section")


def enumerate_headings(path):
    in_fence = False
    with open(path, encoding="utf-8") as handle:
        for number, line in enumerate(handle, start=1):
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            match = HEADING.match(line) if not in_fence else None
            if match:
                yield number, (len(match.group(1)), match.group(2).strip())


def check_body(path, skill_dir, package, report):
    docs = os.path.join(package, "docs") + os.sep
    in_fence = False
    section = ""
    with open(path, encoding="utf-8") as handle:
        for number, line in enumerate(handle, start=1):
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            heading = HEADING.match(line)
            if heading and len(heading.group(1)) == 2:
                section = heading.group(2).strip().lower()
            for target in LINK.findall(strip_code_spans(line)):
                external = re.match(r"^[a-z]+:", target)
                file_part = target.split("#", 1)[0]
                resolved = os.path.normpath(os.path.join(os.path.dirname(path), file_part)) if file_part else path
                if not external and not os.path.exists(resolved):
                    report(path, number, "link", f"`{target}` does not exist")
                if section in LIST_SECTIONS or target.startswith("#"):
                    continue
                if external or not (resolved + os.sep).startswith(docs) and not resolved.startswith(docs):
                    report(path, number, "link-scope", f"`{target}` leaves plugins/tc96/docs/: name it in the text, link it under `## Links`")
            pointers = [(n, t, False) for n, t in POINTER.findall(line)]
            pointers += [(n, t, True) for n, t in LINK_POINTER.findall(line)]
            for name, target, linked in pointers:
                if linked:
                    pointed = [os.path.normpath(os.path.join(os.path.dirname(path), name))]
                    pointed = [p for p in pointed if os.path.isfile(p)]
                else:
                    pointed = pointer_files(name, path, skill_dir, package)
                if not pointed:
                    if not linked:
                        report(path, number, "pointer", f"`{name}` not found in the package")
                    continue
                if not any(section_matches(target, headings_of(p)) for p in pointed):
                    report(path, number, "pointer", f"`{name} § {target.strip()[:60]}` names no heading")


def check_skill(skill_dir, report):
    skill_dir = os.path.abspath(skill_dir)
    skill_md = os.path.join(skill_dir, "SKILL.md")
    package = find_package_root(skill_dir)
    if not os.path.isfile(skill_md) or package is None:
        return False
    files = [skill_md]
    references = os.path.join(skill_dir, "references")
    if os.path.isdir(references):
        files += sorted(os.path.join(references, f) for f in os.listdir(references) if f.endswith(".md"))
    for path in files:
        with open(path, encoding="utf-8") as handle:
            count = sum(1 for _ in handle)
        limit = MAX_LINES.get(os.path.basename(path), MAX_REFERENCE_LINES) if path == skill_md else MAX_REFERENCE_LINES
        if count >= limit:
            report(path, count, "size", f"{count} lines, must be under {limit}")
        check_body(path, skill_dir, package, report)
    check_frontmatter(skill_md, os.path.basename(skill_dir), report)
    check_sections(skill_md, report)
    return True


def main(argv):
    if not argv or any(a in ("-h", "--help") for a in argv):
        print(__doc__.strip(), file=sys.stderr)
        return 2
    findings = []

    def report(path, line, rule, what):
        findings.append(f"{os.path.relpath(path)}:{line} — {rule} — {what}")

    for skill_dir in argv:
        if not check_skill(skill_dir, report):
            print(f"{skill_dir}: no SKILL.md, or not inside plugins/tc96/skills/", file=sys.stderr)
            return 2
    for finding in findings:
        print(finding)
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

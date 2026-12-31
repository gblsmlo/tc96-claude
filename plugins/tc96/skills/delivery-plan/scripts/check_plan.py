#!/usr/bin/env python3
"""Mechanical checks of a delivery plan.

Usage:
  check_plan.py <run folder> <spec path...>   prints one line per failure
  check_plan.py --waves <run folder>          prints the waves of tasks.md
"""
import fnmatch
import re
import sys
from pathlib import Path

TASK_COLUMNS = ["ID", "Task", "Serves", "Write paths", "Reads", "Waits for", "Done when"]
TEST_FOLDERS = {"test", "tests", "__tests__", "e2e"}
TEST_NAME = re.compile(r"[._-](test|spec)\.[^/]+$")
NONE = {"", "-", "—", "none", "n/a"}
END_OF_BUILD_RUNS = ("test:changed", "bdd:ui", "playwright test")
failures = []


def fail(path, line, rule, what):
    failures.append(f"{path}:{line} {rule} {what}")


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def is_separator(line):
    return bool(re.match(r"^\s*\|[\s:|-]+\|\s*$", line))


def section_rows(lines, heading):
    """Table rows under a '## heading' as (line number, cells), header and separator skipped."""
    rows, inside, header_seen = [], False, False
    for n, line in enumerate(lines, 1):
        if line.startswith("## "):
            inside = line[3:].strip().lower() == heading.lower()
            header_seen = False
            continue
        if not inside or not line.lstrip().startswith("|") or is_separator(line):
            continue
        if not header_seen:
            header_seen = True
            continue
        rows.append((n, cells(line)))
    return rows


def split_list(cell):
    parts = re.split(r"<br\s*/?>|,|;", cell)
    return [p.strip().strip("`").strip() for p in parts if p.strip().strip("`").strip()]


def check_spec(spec):
    lines = spec.read_text().splitlines()
    ids = []
    rows = section_rows(lines, "Rules") or section_rows(lines, "Acceptance criteria")
    if not rows:
        fail(spec, 1, "PLAN-01", "no acceptance criteria row")
    for n, c in rows:
        ident = c[0] if c else ""
        if len(c) < 4 or c[3].strip("`—- ") == "" or c[2].strip("—- ") == "":
            fail(spec, n, "PLAN-01", f"criterion {ident or '?'} has no level or no test file")
        ids.append(f"{spec.stem}:{ident}")
    for n, c in section_rows(lines, "Questions") + section_rows(lines, "Open questions"):
        if any(x.strip("—- ") for x in c):
            fail(spec, n, "PLAN-03", f"open question left in the spec: {c[0][:60]}")
    check_feature(spec, [c[0] for _, c in rows if c and c[0]])
    return ids


def check_feature(spec, criteria):
    feature = spec.with_suffix(".feature")
    if not feature.is_file():
        fail(spec, 1, "BDD-10", f"no feature file beside the spec: {feature.name}")
        return
    lines = feature.read_text().splitlines()
    text = "\n".join(lines)
    if not re.search(rf"^[ \t]*(?:@\S+[ \t]+)*@spec-{re.escape(spec.stem)}(?:[ \t]+@\S+)*[ \t]*\n\s*Feature:", text, re.M):
        fail(feature, 1, "BDD-03", f"Feature: is not tagged @spec-{spec.stem}")
    for words in ("As a", "I want", "So that"):
        if not re.search(rf"^\s*{words}\b", text, re.M):
            fail(feature, 1, "BDD-01", f"the story has no '{words}' line")
    rules, examples, current, pending_tags, rule_tags = {}, {}, None, [], []
    for n, line in enumerate(lines, 1):
        s = line.strip()
        if s.startswith("@"):
            pending_tags += s.split()
            continue
        m = re.match(r"Rule:\s*(AC-\d+)\b", s)
        if m:
            current = m.group(1)
            rules[current] = n
            rule_tags = pending_tags
        elif re.match(r"(Example|Scenario|Scenario Outline|Scenario Template):", s):
            for tag in set(pending_tags + rule_tags):
                if re.fullmatch(r"@AC-\d+", tag):
                    examples.setdefault(tag[1:], []).append((n, current))
        if s and not s.startswith("#"):
            pending_tags = []
    for ac in criteria:
        if ac not in rules:
            fail(feature, 1, "BDD-02", f"{ac} has no 'Rule: {ac}'")
        if ac not in examples:
            fail(feature, rules.get(ac, 1), "BDD-03", f"{ac} has no example tagged @{ac}")
    for ac, found in examples.items():
        for n, rule in found:
            if ac not in criteria:
                fail(feature, n, "BDD-03", f"@{ac} is not a criterion of {spec.name}")
            elif rule != ac:
                fail(feature, n, "BDD-03", f"@{ac} sits under Rule: {rule or 'none'}")


def parse_tasks(tasks_md):
    lines = tasks_md.read_text().splitlines()
    header_line = next((n for n, l in enumerate(lines, 1) if l.lstrip().startswith("|")), None)
    if header_line is None or cells(lines[header_line - 1]) != TASK_COLUMNS:
        fail(tasks_md, header_line or 1, "PLAN-06", "tasks table lacks the seven columns " + " | ".join(TASK_COLUMNS))
        return {}
    tasks = {}
    for n, line in enumerate(lines[header_line:], header_line + 1):
        if not line.lstrip().startswith("|") or is_separator(line):
            continue
        c = cells(line)
        if len(c) != 7:
            fail(tasks_md, n, "PLAN-06", f"row has {len(c)} cells, expected 7")
            continue
        tasks[c[0]] = {"line": n, "serves": split_list(c[2]),
                       "paths": [re.sub(r"\s*\(new\)", "", p.replace("`", "")).strip() for p in split_list(c[3])],
                       "reads": [r for r in split_list(c[4]) if r.lower() not in NONE],
                       "waits": [w for w in split_list(c[5]) if w.lower() not in NONE],
                       "done": c[6]}
    return tasks


def is_glob(path):
    return any(ch in path for ch in "*?[")


def is_test(path):
    parts = path.split("/")
    return bool(TEST_FOLDERS & set(parts[:-1])) or bool(TEST_NAME.search(parts[-1]))


def waves_of(tasks):
    """The tasks grouped by wave, and the tasks no wave can take (a circle or an unknown ID)."""
    done, waves = set(), []
    while len(done) < len(tasks):
        wave = [t for t in tasks if t not in done and all(w in done for w in tasks[t]["waits"])]
        if not wave:
            return waves, [t for t in tasks if t not in done]
        waves.append(wave)
        done.update(wave)
    return waves, []


def reaches(tasks, a, b):
    seen, stack = set(), [a]
    while stack:
        t = stack.pop()
        if t == b:
            return True
        if t in seen or t not in tasks:
            continue
        seen.add(t)
        stack.extend(tasks[t]["waits"])
    return False


def overlap(p, q):
    return p == q or fnmatch.fnmatch(p, q) or fnmatch.fnmatch(q, p)


def check_tasks(tasks_md, tasks, ac_ids):
    served = set()
    root = tasks_md.resolve().parents[3]
    written = [p for t in tasks.values() for p in t["paths"]]
    for tid, t in tasks.items():
        served.update(t["serves"])
        if not t["paths"]:
            fail(tasks_md, t["line"], "PLAN-06", f"task {tid} has no write paths")
        units = [p for p in t["paths"] if not is_glob(p) and not is_test(p)]
        if len(units) > 1:
            fail(tasks_md, t["line"], "PLAN-12", f"task {tid} writes {len(units)} files that are not tests "
                 f"({', '.join(units)}); one unit per task")
        if not t["reads"]:
            fail(tasks_md, t["line"], "PLAN-14", f"task {tid} names no file to read")
        for r in t["reads"]:
            if is_glob(r):
                fail(tasks_md, t["line"], "PLAN-14", f"task {tid} reads the glob {r}; name the file")
            elif not (root / r).is_file() and not any(overlap(r, w) for w in written):
                fail(tasks_md, t["line"], "PLAN-14", f"task {tid} reads {r}, which is not in the repository and is written by no task")
        for w in t["waits"]:
            if w not in tasks:
                fail(tasks_md, t["line"], "PLAN-05", f"task {tid} waits for {w}, which is not a task")
            elif not any(overlap(p, q) for p in t["reads"] + t["paths"] for q in tasks[w]["paths"]):
                fail(tasks_md, t["line"], "PLAN-13", f"task {tid} waits for {w} and reads or writes none of its files")
        if "`" not in t["done"] or not t["done"].replace("`", "").strip():
            fail(tasks_md, t["line"], "PLAN-06", f"task {tid} has no command in Done when")
        for run in END_OF_BUILD_RUNS:
            if run in t["done"]:
                fail(tasks_md, t["line"], "PLAN-06", f"task {tid} runs `{run}` in Done when; it runs once at the end of the build")
    for ac in ac_ids:
        if ac not in served:
            fail(tasks_md, 1, "PLAN-02", f"{ac} is served by no task")
    ids = list(tasks)
    for i, a in enumerate(ids):
        for b in ids[i + 1:]:
            shared = [p for p in tasks[a]["paths"] for q in tasks[b]["paths"] if overlap(p, q)]
            if shared and not (reaches(tasks, a, b) or reaches(tasks, b, a)):
                fail(tasks_md, tasks[b]["line"], "PLAN-05", f"tasks {a} and {b} share {shared[0]} with no Waits for between them")
            for reader, writer in ((a, b), (b, a)):
                read = [r for r in tasks[reader]["reads"] for q in tasks[writer]["paths"] if overlap(r, q)]
                if read and not shared and not reaches(tasks, reader, writer):
                    fail(tasks_md, tasks[reader]["line"], "PLAN-13", f"task {reader} reads {read[0]}, written by {writer}, and does not wait for it")
    stuck = waves_of(tasks)[1]
    if stuck and all(w in tasks for t in stuck for w in tasks[t]["waits"]):
        fail(tasks_md, tasks[stuck[0]]["line"], "PLAN-05", f"tasks {', '.join(stuck)} wait for each other in a circle")


RULE_ID = re.compile(r"\b([A-Z]+(?:-[A-Z]+)*)-(\d+)\b")
RULE_DEF = re.compile(r"^\s*(?:[-*]\s+\*\*`|\|\s*`)([A-Z]+(?:-[A-Z]+)*-\d+)`")


def project_rules(root):
    """Rule IDs the project's docs define, by family: a bold bullet or the first cell of a table row."""
    rules = {}
    docs = root / "docs"
    if not docs.is_dir():
        return rules
    for doc in sorted(docs.rglob("*.md")):
        if {"runs", "specs"} & set(doc.relative_to(docs).parts[:1]):
            continue
        for line in doc.read_text().splitlines():
            m = RULE_DEF.match(line)
            if m:
                rules.setdefault(m.group(1).rsplit("-", 1)[0], set()).add(m.group(1))
    return rules


def check_criteria(criteria_md, ac_ids, tasks_md):
    lines = criteria_md.read_text().splitlines()
    text = "\n".join(l for l in lines if l.lstrip().startswith("|"))
    for ac in ac_ids:
        if ac not in text:
            fail(criteria_md, 1, "PLAN-02", f"no criteria row for {ac}")
    sources = {cells(l)[2] for l in lines if l.lstrip().startswith("|") and not is_separator(l) and len(cells(l)) > 2}
    covered = {m.group(0) for s in sources for m in RULE_ID.finditer(s)}
    covered |= {m.group(0) for l in section_lines(lines, "Not applicable") for m in RULE_ID.finditer(l)}
    cited = covered | {m.group(0) for m in RULE_ID.finditer(tasks_md.read_text())} if tasks_md.is_file() else covered
    root = criteria_md.resolve().parents[3]
    if (root / "docs" / "SECURITY.md").is_file():
        waived = any(l.lstrip("-* ").lower().startswith("security") for l in section_lines(lines, "Not applicable"))
        if "security" not in {s.strip("` ").lower() for s in sources} and not waived:
            fail(criteria_md, 1, "PLAN-11", "docs/SECURITY.md exists; no row with Source security and no security line under Not applicable")
    defined = project_rules(root)
    for family in sorted({rid.rsplit("-", 1)[0] for rid in cited} & set(defined)):
        missing = sorted(defined[family] - covered, key=lambda r: int(r.rsplit("-", 1)[1]))
        if missing:
            fail(criteria_md, 1, "PLAN-02", f"{family}-* is cited; no row and no Not applicable line for {', '.join(missing)}")


def section_lines(lines, heading):
    out, inside = [], False
    for line in lines:
        if line.startswith("## "):
            inside = line[3:].strip().lower() == heading.lower()
            continue
        if inside:
            out.append(line)
    return out


def print_waves(run):
    tasks_md = run / "tasks.md"
    tasks = parse_tasks(tasks_md) if tasks_md.is_file() else {}
    waves, stuck = waves_of(tasks)
    for n, wave in enumerate(waves, 1):
        print(f"Wave {n}: {', '.join(wave)}")
    if failures or stuck or not tasks:
        print("\n".join(failures + ([f"{tasks_md}:1 PLAN-05 no wave can take {', '.join(stuck)}"] if stuck else [])
                        + ([] if tasks or failures else [f"{tasks_md}:1 PLAN-06 no task found"])))
        return 1
    print(f"Waves: {len(waves)}, widest {max(len(w) for w in waves)}, tasks {len(tasks)}")
    return 0


def main(argv):
    if len(argv) == 3 and argv[1] == "--waves":
        return print_waves(Path(argv[2]))
    if len(argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    run = Path(argv[1])
    ac_ids = []
    for s in argv[2:]:
        spec = Path(s)
        if spec.is_file():
            ac_ids += check_spec(spec)
        else:
            fail(spec, 1, "PLAN-01", "spec file not found")
    tasks_md, criteria_md = run / "tasks.md", run / "criteria.md"
    for f in (tasks_md, criteria_md):
        if not f.is_file():
            fail(f, 1, "PLAN-06" if f is tasks_md else "PLAN-02", "file not found")
    if tasks_md.is_file():
        check_tasks(tasks_md, parse_tasks(tasks_md), ac_ids)
    if criteria_md.is_file():
        check_criteria(criteria_md, ac_ids, tasks_md)
    print("\n".join(failures))
    return 1 if failures else 0


sys.exit(main(sys.argv))

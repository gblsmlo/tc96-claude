#!/usr/bin/env bash
# Regenerates references/id-map.md in every drizzle-* skill.
# An ID the foundation skill `drizzle` owns maps to its rule file (front matter `id` and `aliases` of
# skills/drizzle/references/rules/*.md). An ID that still lives in plugins/tc96/docs/drizzle maps to
# the title and section of that note. Authoring tool: it writes into the sibling skills, so it does
# not ship in a .skill package. Each skill gets only the ID families it cites.
#   bash skills/drizzle-review/scripts/generate-id-map.sh
set -euo pipefail
SKILLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILLS_DIR="$SKILLS_DIR" python3 <<'PYEOF'
import os, re, pathlib, datetime
skills = pathlib.Path(os.environ["SKILLS_DIR"])
docs = skills.parent / "docs" / "drizzle"
rules = skills / "drizzle" / "references" / "rules"
HUB = "drizzle-orm.md"
KEEP = {
    "drizzle-review":   lambda i: True,
    "drizzle-query":    lambda i: re.match(r"DRZ-(CORE|REL|RQB)-|DRZ-QUERY-0[1-3]$", i),
    "drizzle-mutation": lambda i: re.match(r"DRZ-(CORE|TX)-|DRZ-QUERY-0[4-9]$", i),
    "drizzle-zod":      lambda i: re.match(r"DRZ-(CORE|ZOD)-", i),
}
# 1. IDs the foundation owns: id and aliases from each rule file's front matter.
owned = {}  # id -> (rule file name, title)
for f in sorted(rules.glob("*.md")):
    m = re.match(r"---\n(.*?)\n---", f.read_text(encoding="utf-8"), re.S)
    if not m:
        continue
    fm = m.group(1)
    rid = re.search(r"^id: (\S+)", fm, re.M)
    title = re.search(r"^title: (.+)$", fm, re.M)
    if not rid:
        continue
    owned[rid.group(1)] = (f.name, title.group(1).strip() if title else "")
    al = re.search(r"^aliases:\n((?:\s+- .+\n?)+)", fm + "\n", re.M)
    if al:
        for a in re.findall(r"- (\S+)", al.group(1)):
            owned[a] = (f.name, title.group(1).strip() if title else "")
owned.setdefault("DRZ-SCHEMA-01", owned["DRZ-CORE-02"])  # alias named in rules/core-export-tables.md notes
# 2. IDs that still live in the notes of plugins/tc96/docs/drizzle.
ROW = re.compile(r"^\| `(DRZ-[A-Z]+-\d+)` \| (.*)$")
body, title = {}, {}
for f in sorted(docs.glob("drizzle*.md"), key=lambda p: (p.name != HUB, p.name)):
    t = f.read_text(encoding="utf-8")
    title[f.name] = re.search(r"^titulo: (.+)$", t, re.M).group(1)
    section = "—"
    for line in t.splitlines():
        if line.startswith("## "):
            section = line[3:].strip()
        m = ROW.match(line)
        if not m or not re.search(r"\*\*(MUST|NEVER)\*\*", m.group(2)):
            continue
        rid = m.group(1)
        if f.name != HUB:
            body.setdefault(rid, (f.name, section))
        elif rid not in body:
            body[rid] = (f.name, section)
ids = sorted(set(body) | set(owned), key=lambda i: (i.split("-")[1], int(i.split("-")[2])))
today = datetime.date.today().isoformat()
for skill, keep in KEEP.items():
    rows = [i for i in ids if keep(i)]
    fam = "every ID" if skill == "drizzle-review" else "the ID families this skill cites (`drizzle-review` carries the full map)"
    out = ["---", f"description: Where the body of each DRZ-* ID of {skill} lives, generated from the rule files and the notes.",
           "generated-by: skills/drizzle-review/scripts/generate-id-map.sh", f"generated-at: {today}", "---", "",
           "# ID map", "",
           f"An index of {fam}, not a copy: open the file in the second column, at the section in the third, only when a finding needs the rule's body. An ID in `drizzle/references/rules/` is owned by the foundation skill `drizzle`; any other row names a note listed in `docs:` of the skill."
           + (" `DRZ-SCHEMA-01` is an alias of `DRZ-CORE-02`." if skill == "drizzle-review" else ""),
           "Regenerate with `bash skills/drizzle-review/scripts/generate-id-map.sh`.", "",
           "| ID | Body in | Section |", "| --- | --- | --- |"]
    for i in rows:
        if i in owned:
            name, t = owned[i]
            out.append(f"| `{i}` | [{name}](../../drizzle/references/rules/{name}) | {t} |")
        else:
            b, sec = body[i]
            out.append(f"| `{i}` | {title[b]} | {sec} |")
    (skills / skill / "references" / "id-map.md").write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"written: {skill}/references/id-map.md ({len(rows)} IDs)")
PYEOF

#!/usr/bin/env python3
"""Mechanical checks of a product folder. Usage: check_product.py docs/product/<slug>"""
import re
import sys
from pathlib import Path

PHASES = ["intake", "problem", "market", "fit", "metrics", "risk", "plan", "monitor", "learn"]
GATED = ["problem", "market", "fit", "metrics", "risk", "plan", "learn"]
FILES = {p: [f"{p}.md"] for p in PHASES}
FILES["market"] = ["market.md", "reviews.md"]
FILES["plan"] = ["plan.md", "briefing.md"]
FILES["learn"] = ["decision.md"]
STATUSES = {"active", "waiting", "building", "live", "stopped"}
KINDS = {"direct", "indirect", "nothing"}
THEMES = {"pain", "request", "praise", "left"}
MAX_ROUNDS = 3
DATE = re.compile(r"\d{4}-\d{2}-\d{2}")
PLACEHOLDER = re.compile(r"^<[^>]*>$")
failures = []


def fail(path, line, rule, what):
    failures.append(f"{path}:{line} {rule} {what}")


def cells(line):
    return [c.strip() for c in re.split(r"(?<!\\)\|", line.strip().removeprefix("|").removesuffix("|"))]


def empty(value):
    return value.strip("`—- ").lower() in {"", "none", "n/a", "tbd", "?"} or bool(PLACEHOLDER.match(value))


def unknown(value):
    return empty(value) or "unverified" in value.lower()


def number(value):
    found = re.search(r"-?\d+(?:[.,]\d+)?", value)
    return float(found.group().replace(",", ".")) if found else None


class Doc:
    def __init__(self, path):
        self.path = path
        self.lines = path.read_text(encoding="utf-8").splitlines()

    def field(self, name):
        for n, line in enumerate(self.lines, 1):
            if line.startswith(f"{name}:"):
                return n, line[len(name) + 1:].strip()
        return 1, ""

    def table(self, heading):
        """Rows under '## heading' as (line number, {column: value})."""
        rows, inside, header = [], False, None
        for n, line in enumerate(self.lines, 1):
            if line.startswith("## "):
                inside, header = line[3:].strip() == heading, None
            elif inside and line.lstrip().startswith("|"):
                row = cells(line)
                if header is None:
                    header = row
                elif not all(re.fullmatch(r":?-+:?", c) for c in row):
                    row += [""] * (len(header) - len(row))
                    rows.append((n, dict(zip(header, row))))
        return rows

    def body(self, heading):
        text, inside = [], False
        for line in self.lines:
            if line.startswith("## "):
                inside = line[3:].strip() == heading
            elif inside:
                text.append(line)
        return "\n".join(text).strip()


def need_sections(doc, rule, *headings):
    for heading in headings:
        if empty(doc.body(heading)):
            fail(doc.path, 1, rule, f"section '## {heading}' is missing or empty")


def need_sources(doc, heading):
    rows = doc.table(heading)
    for n, row in rows:
        if empty(row.get("Source", "")):
            fail(doc.path, n, "PROD-02", f"row of '{heading}' has no source")
        if not DATE.search(row.get("Date", "")):
            fail(doc.path, n, "PROD-02", f"row of '{heading}' has no date (YYYY-MM-DD)")
    return rows


def check_state(folder):
    path = folder / "state.md"
    if not path.is_file():
        fail(path, 1, "PROD-12", "missing file")
        return None, set()
    doc = Doc(path)
    line, phase = doc.field("Phase")
    if phase not in PHASES:
        fail(path, line, "PROD-12", f"unknown phase '{phase}'")
        return None, set()
    line, status = doc.field("Status")
    if status not in STATUSES:
        fail(path, line, "PROD-12", f"unknown status '{status}'")
    verdicts, failed = {}, {}
    for n, row in doc.table("Gates"):
        name, verdict = row.get("Phase", ""), row.get("Verdict", "")
        if name not in GATED or verdict not in {"pass", "fail", "reopened"}:
            fail(path, n, "PROD-12", f"gate line with unknown phase or verdict: {name}, {verdict}")
            continue
        verdicts[name] = verdict
        failed[name] = failed.get(name, 0) + 1 if verdict == "fail" else 0
    for name in GATED:
        if PHASES.index(name) < PHASES.index(phase) and verdicts.get(name) != "pass":
            fail(path, line, "PROD-12", f"phase is '{phase}' but the gate of '{name}' has not passed")
    if failed.get(phase, 0) >= MAX_ROUNDS and status != "waiting":
        fail(path, line, "PROD-12", f"gate of '{phase}' failed {failed[phase]} times: status must be waiting")
    people = {row["ID"] for _, row in doc.table("Person") if not empty(row.get("Answer", ""))}
    return phase, people


def check_hypotheses(folder, reached, people):
    path = folder / "hypotheses.md"
    if not path.is_file():
        if "problem" in reached:
            fail(path, 1, "PROD-08", "missing file")
        return {}
    doc, known = Doc(path), {}
    for n, row in doc.table("Hypotheses"):
        ident = row.get("ID", "")
        if not re.fullmatch(r"H-\d+", ident) or ident in known:
            fail(path, n, "PROD-08", f"bad or repeated ID '{ident}'")
            continue
        known[ident] = row
        if row.get("Born in") not in PHASES:
            fail(path, n, "PROD-08", f"{ident} does not say the phase it was born in")
        if row.get("Critical") not in {"yes", "no"}:
            fail(path, n, "PROD-08", f"{ident} does not say if it is critical (yes or no)")
        accepted = re.fullmatch(r"accepted (P-\d+)", row.get("Status", ""))
        if accepted and accepted.group(1) not in people:
            fail(path, n, "PROD-09", f"{ident} cites {accepted.group(1)}, which has no answer in state.md")
        if "risk" in reached and row.get("Critical") == "yes" and not accepted:
            if row.get("Status") == "open" or empty(row.get("Test and result", "")):
                fail(path, n, "PROD-09", f"critical {ident} has no test result and no accepted risk")
    if "problem" in reached and not known:
        fail(path, 1, "PROD-08", "no hypothesis")
    return known


def check_intake(doc):
    if doc.field("Kind")[1] not in {"idea", "feedback", "bug", "request", "metric-alert"}:
        fail(doc.path, doc.field("Kind")[0], "PROD-02", "unknown kind")
    if empty(doc.field("Origin")[1]):
        fail(doc.path, 1, "PROD-02", "no origin")
    need_sections(doc, "PROD-02", "Input", "Duplicates")


def check_problem(doc):
    need_sections(doc, "PROD-01", "Problem", "Against")
    rows = need_sources(doc, "Evidence")
    levels = {row.get("Level", "") for _, row in rows}
    for n, row in rows:
        if not re.fullmatch(r"E[0-3]", row.get("Level", "")):
            fail(doc.path, n, "PROD-02", "evidence with no level (E0 to E3)")
    if not levels & {"E1", "E2", "E3"}:
        fail(doc.path, 1, "PROD-02", "no evidence above opinion (E0)")


def check_market(doc):
    rows = need_sources(doc, "Alternatives")
    for n, row in rows:
        if row.get("Kind") not in KINDS:
            fail(doc.path, n, "PROD-04", f"unknown kind '{row.get('Kind')}'")
    if len(rows) < 3:
        fail(doc.path, 1, "PROD-04", f"{len(rows)} alternatives, needs 3")
    if not any(row.get("Kind") == "nothing" for _, row in rows):
        fail(doc.path, 1, "PROD-04", "no alternative of kind 'nothing'")
    need_sections(doc, "PROD-04", "Benchmark", "Expected by default", "Size")
    if not need_sources(doc, "Gaps"):
        fail(doc.path, 1, "PROD-05", "no gap")
    need_sources(doc, "Reference numbers")
    for n, row in doc.table("Negatives"):
        first, second = row.get("Search 1", ""), row.get("Search 2", "")
        if empty(first) or empty(second) or first == second:
            fail(doc.path, n, "PROD-03", "negative claim without two different searches")


def check_reviews(doc, folder, known):
    if not empty(doc.field("Not applicable")[1]):
        return
    if not need_sources(doc, "Read"):
        fail(doc.path, 1, "PROD-15", "no app read, and no 'Not applicable' line")
    themes = {}
    for n, row in doc.table("Themes"):
        themes[row.get("ID")] = row
        if row.get("Kind") not in THEMES:
            fail(doc.path, n, "PROD-15", f"unknown kind '{row.get('Kind')}'")
        count = re.fullmatch(r"(\d+) of (\d+)", row.get("Mentions", ""))
        if not count or not 0 < int(count.group(1)) <= int(count.group(2)):
            fail(doc.path, n, "PROD-15", f"{row.get('ID')} does not say 'n of m' mentions")
        if empty(row.get("Source", "")):
            fail(doc.path, n, "PROD-02", f"{row.get('ID')} has no source")
    if not themes:
        fail(doc.path, 1, "PROD-15", "no theme")
    market = folder / "market.md"
    gaps = {row.get("ID") for _, row in Doc(market).table("Gaps")} if market.is_file() else set()
    opportunities = doc.table("Opportunities")
    if not opportunities:
        fail(doc.path, 1, "PROD-15", "no opportunity")
    for n, row in opportunities:
        origin = set(re.findall(r"\bV-\d+\b", row.get("From", "")))
        if not origin or not origin <= set(themes):
            fail(doc.path, n, "PROD-15", f"{row.get('ID')} comes from no theme of the table")
        goes = row.get("Goes to", "")
        cited = set(re.findall(r"\b[GH]-\d+\b", goes))
        if not re.match(r"dropped: \S", goes) and (not cited or not cited <= gaps | set(known)):
            fail(doc.path, n, "PROD-15", f"{row.get('ID')} goes to no known G-n or H-n, and is not 'dropped: <reason>'")
    need_sections(doc, "PROD-15", "Limits")


def check_fit(doc, folder):
    for name in ("Segment", "Value"):
        if empty(doc.field(name)[1]):
            fail(doc.path, 1, "PROD-05", f"no {name}")
    line, text = doc.field("Differentiator")
    market = folder / "market.md"
    gaps = {row.get("ID") for _, row in Doc(market).table("Gaps")} if market.is_file() else set()
    cited = set(re.findall(r"\bG-\d+\b", text))
    if not cited or not cited <= gaps:
        fail(doc.path, line, "PROD-05", "the differentiator cites no gap of market.md")
    factors = {row.get("Factor"): (n, row) for n, row in doc.table("Score")}
    for name in ("Reach", "Impact", "Confidence", "Effort"):
        n, row = factors.get(name, (1, {}))
        if number(row.get("Value", "")) is None or empty(row.get("Source", "")):
            fail(doc.path, n, "PROD-02", f"{name} has no value or no source")
    need_sections(doc, "PROD-05", "Not doing")


def check_metrics(doc, people):
    rows = doc.table("Main metric")
    if len(rows) != 1:
        fail(doc.path, 1, "PROD-06", f"{len(rows)} main metrics, needs 1")
    for n, row in rows:
        values = {}
        for name, rule in (("Baseline", "PROD-06"), ("Target", "PROD-06"), ("Stop at", "PROD-07")):
            values[name] = None if unknown(row.get(name, "")) else number(row[name])
            if values[name] is None:
                fail(doc.path, n, rule, f"main metric has no number in '{name}'")
        if not re.search(r"D\+\d+", row.get("Deadline", "")):
            fail(doc.path, n, "PROD-06", "main metric has no deadline (D+n)")
        if empty(row.get("Read from", "")):
            fail(doc.path, n, "PROD-06", "main metric does not say where it is read from")
        if None not in values.values():
            low, high = sorted((values["Baseline"], values["Target"]))
            if low == high:
                fail(doc.path, n, "PROD-06", "the target equals the baseline")
            elif not low <= values["Stop at"] <= high or values["Stop at"] == values["Target"]:
                fail(doc.path, n, "PROD-07", "'Stop at' is not between the baseline and the target")
    guardrails = doc.table("Guardrails")
    if not guardrails:
        fail(doc.path, 1, "PROD-07", "no guardrail")
    for n, row in guardrails:
        if number(row.get("Limit", "")) is None or empty(row.get("Action when broken", "")):
            fail(doc.path, n, "PROD-07", "guardrail with no numeric limit or no action")
    if not people:
        fail(doc.path, 1, "PROD-07", "no decision of the person (P-n) in state.md")


def check_risk(doc, known):
    need_sections(doc, "PROD-09", "Pre-mortem")
    rows = doc.table("Risks")
    if not rows:
        fail(doc.path, 1, "PROD-09", "no risk")
    for n, row in rows:
        if row.get("Level") == "high" and empty(row.get("Mitigation", "")):
            fail(doc.path, n, "PROD-09", f"high risk {row.get('ID')} has no mitigation")
        for ident in re.findall(r"\bH-\d+\b", row.get("Hypothesis", "")):
            if ident not in known:
                fail(doc.path, n, "PROD-08", f"{ident} is not in hypotheses.md")


def check_plan(doc):
    need_sections(doc, "PROD-10", "Scope")
    for heading in ("Rollout", "Checkpoints"):
        if not doc.table(heading):
            fail(doc.path, 1, "PROD-10", f"no row in '{heading}'")
    for name in ("Trigger", "Owner", "How"):
        if empty(doc.field(name)[1]):
            fail(doc.path, 1, "PROD-10", f"rollback has no {name}")


def check_monitor(doc):
    line, launched = doc.field("Launched")
    if not DATE.fullmatch(launched):
        fail(doc.path, line, "PROD-10", "no launch date")
    for n, row in doc.table("Readings"):
        if number(row.get("Reading", "")) is None or empty(row.get("Source", "")):
            fail(doc.path, n, "PROD-02", "reading with no number or no source")
        if row.get("State") == "guardrail broken" and empty(doc.body("Actions")):
            fail(doc.path, n, "PROD-07", "broken guardrail with no action")


def check_decision(doc, known):
    line, choice = doc.field("Recommendation")
    if choice not in {"continue", "iterate", "pivot", "stop"}:
        fail(doc.path, line, "PROD-11", f"unknown recommendation '{choice}'")
    if number(doc.field("Because")[1]) is None:
        fail(doc.path, doc.field("Because")[0], "PROD-11", "the reason has no number")
    judged = {row.get("ID") for _, row in doc.table("Hypotheses")}
    for ident in sorted(set(known) - judged):
        fail(doc.path, 1, "PROD-11", f"{ident} has no verdict")
    if choice in {"iterate", "pivot"}:
        line, fell = doc.field("Fell")
        born = known.get(fell, {}).get("Born in")
        if born is None:
            fail(doc.path, line, "PROD-11", "'Fell' names no hypothesis of hypotheses.md")
        elif doc.field("Reopens")[1] != born:
            fail(doc.path, doc.field("Reopens")[0], "PROD-11", f"{fell} was born in '{born}': reopen that phase")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    folder = Path(sys.argv[1])
    if not folder.is_dir():
        sys.exit(f"not a folder: {folder}")
    phase, people = check_state(folder)
    if phase:
        reached = PHASES[: PHASES.index(phase) + 1]
        docs = {}
        for name in reached:
            for file in FILES[name]:
                if (folder / file).is_file():
                    docs[file] = Doc(folder / file)
                else:
                    fail(folder / file, 1, "PROD-12", f"phase '{name}' has no document")
        known = check_hypotheses(folder, reached, people)
        checks = {
            "intake.md": check_intake,
            "problem.md": check_problem,
            "market.md": check_market,
            "reviews.md": lambda d: check_reviews(d, folder, known),
            "fit.md": lambda d: check_fit(d, folder),
            "metrics.md": lambda d: check_metrics(d, people),
            "risk.md": lambda d: check_risk(d, known),
            "plan.md": check_plan,
            "monitor.md": check_monitor,
        }
        for file, check in checks.items():
            if file in docs:
                check(docs[file])
        if "learn" in reached:
            for path in sorted(folder.glob("decision*.md"))[-1:]:
                check_decision(Doc(path), known)
    for line in failures:
        print(line)
    print(f"check_product: {len(failures)} failures")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()

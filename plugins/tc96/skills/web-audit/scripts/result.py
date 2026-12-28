"""Saves an audit as result.json and writes its page. Called by audit.sh; the shape is in references/result.md."""
import json
import os
import re
import statistics
import sys
from datetime import datetime, timezone

SCHEMA = "tc96-audit-result/v1"
SEVERITIES = ["stops", "poor", "improve"]
AREAS = ["performance", "accessibility", "react", "routes"]
STATUSES = ["open", "fixed", "undone"]
DURING_USE = ("inp", "cls")
NAME = re.compile(r"[a-z0-9]+([.-][a-z0-9]+)*")


def stop(message):
    sys.exit(f"error: {message}. The shape is in web-audit/references/result.md")


def read(path):
    try:
        with open(path) as file:
            return json.load(file)
    except (OSError, ValueError) as error:
        sys.exit(f"error: cannot read {path}: {error}")


def write(path, text):
    with open(path, "w") as file:
        file.write(text)


def rating(value, good, poor):
    if value <= good:
        return "good"
    return "poor" if poor is not None and value > poor else "improve"


def summary(loads, use):
    """The middle value of each metric; INP and CLS come from the use of the page when it was recorded."""
    metrics = {}
    for key, limits in loads[0]["metrics"].items():
        source = use if use and key in DURING_USE else loads
        values = [report["metrics"][key]["value"] for report in source if report["metrics"][key]["value"] is not None]
        if not values:
            metrics[key] = None
            continue
        middle = statistics.median(values)
        metrics[key] = {
            "value": middle, "min": min(values), "max": max(values), "values": values,
            "rating": rating(middle, limits["good"], limits["poor"]),
        }
    return metrics


def visits_of(reports):
    visits = {}
    for report in reports:
        for row in report["routes"]:
            if row.get("change"):
                visits.setdefault(row["route"] or row["path"], []).append(row)
    return visits


def wait_of(change):
    """From the click to the end of the wait: the content, or the last loading mark when it left later. None when neither was seen."""
    loading = change.get("loading")
    if loading and loading["until"] is None:
        return float("inf")
    known = [value for value in (change["content"], loading and loading["until"]) if value is not None]
    return max(known) if known else None


def by_route(use, repeats):
    """One row per route: the visit in the middle by its wait. Repeats begin with an empty cache, so a route that has them ignores its other visits."""
    visits = {**visits_of(use), **visits_of(repeats)}
    routes = {}
    for name, rows in visits.items():
        measured = sorted((row for row in rows if wait_of(row["change"]) is not None), key=lambda row: wait_of(row["change"]))
        middle = measured[len(measured) // 2] if measured else rows[-1]
        interactions = [row["inp"] for row in rows if row["inp"] is not None]
        routes[name] = {
            **middle["change"], "steps": during(middle["change"]), "path": middle["path"], "visits": len(rows),
            "inp": max(interactions) if interactions else None, "cls": max(row["cls"] for row in rows),
            "longTasks": middle["longTasks"], "commits": middle["commits"],
        }
    return routes


def during(change):
    end = max(change["content"] or 0, change["resolved"] or 0, wait_of(change) or 0)
    return [step for step in change["steps"] if step["from"] <= end]


def route_rows(before, after):
    old, new = by_route(*before), by_route(*after)
    rows = [{"name": name, **new.get(name, row), "before": row["content"] if name in new else None} for name, row in {**new, **old}.items()]
    return sorted(rows, key=lambda row: (wait_of(row) is None, -(wait_of(row) or 0)))


def check_finding(number, finding):
    where = f"finding {number}"
    if not isinstance(finding, dict):
        stop(f"{where} is not an object")
    for field in ("title", "severity", "area", "where", "change"):
        if not finding.get(field):
            stop(f"{where} has no {field}")
    for field, allowed in (("severity", SEVERITIES), ("area", AREAS), ("status", STATUSES)):
        if finding.get(field, allowed[0]) not in allowed:
            stop(f"{where}: {field} is one of {', '.join(allowed)}")
    if not str(finding.get("source", "https://")).startswith("https://"):
        stop(f"{where}: source is an https address")


def save(folder, reports_folder):
    try:
        audit = json.load(sys.stdin)
    except ValueError as error:
        stop(f"the audit is not JSON: {error}")
    if not isinstance(audit, dict):
        stop("the audit is not an object")
    for field in ("title", "conditions", "pages"):
        if not audit.get(field):
            stop(f"the audit has no {field}")
    for number, finding in enumerate(audit.get("findings", []), 1):
        check_finding(number, finding)

    def load(names):
        for name in names:
            if not NAME.fullmatch(str(name)):
                stop(f"'{name}' is not the name of a report")
        return [read(os.path.join(reports_folder, f"{name}.json")) for name in names]

    pages = []
    for page in audit["pages"]:
        if not page.get("name") or not page.get("loads"):
            stop("a page needs a name and its loads")
        loads, use = load(page["loads"]), load(page.get("use", []))
        after, after_use = load(page.get("afterLoads", [])), load(page.get("afterUse", []))
        changes, after_changes = load(page.get("changes", [])), load(page.get("afterChanges", []))
        last = after_use or after or use or loads
        pages.append({
            "name": page["name"], "address": loads[0]["page"], "viewport": loads[0]["viewport"],
            "limits": {key: {"good": metric["good"], "poor": metric["poor"]} for key, metric in loads[0]["metrics"].items()},
            "metrics": summary(loads, use), "after": summary(after, after_use) if after else None,
            "load": (after or loads)[0], "last": last[-1], "routes": route_rows((use, changes), (after_use, after_changes)),
        })
    findings = sorted(audit.get("findings", []), key=lambda finding: SEVERITIES.index(finding["severity"]))
    result = {
        "schema": SCHEMA, "title": audit["title"], "language": audit.get("language", "en"),
        "at": datetime.now(timezone.utc).isoformat(timespec="seconds"), "summary": audit.get("summary", ""),
        "conditions": audit["conditions"], "pages": pages,
        "findings": [{"status": "open", **finding} for finding in findings],
        "byHand": audit.get("byHand", []), "notKnown": audit.get("notKnown", []),
    }
    path = os.path.join(folder, "result.json")
    write(path, json.dumps(result, indent=2, ensure_ascii=False))
    print(f"saved: {path}")


def page(folder, template):
    path = os.path.join(folder, "result.json")
    if not os.path.exists(path):
        sys.exit(f"error: no saved audit in {folder}; result saves one, results lists them")
    result = read(path)
    # "<" ends the script element or opens a comment inside it.
    data = json.dumps(result, ensure_ascii=False).replace("<", "\\u003c")
    with open(template) as file:
        html = file.read()
    target = os.path.join(folder, "index.html")
    write(target, html.replace("__RESULT__", data, 1))
    print(target)


def show_list(folder):
    names = sorted(name for name in os.listdir(folder) if os.path.exists(os.path.join(folder, name, "result.json"))) if os.path.isdir(folder) else []
    for name in names:
        result = read(os.path.join(folder, name, "result.json"))
        print(f"{name} — {result['at'][:10]} — {result['title']}")
    if not names:
        print("no saved audit")


{"save": save, "page": page, "list": show_list}[sys.argv[1]](*sys.argv[2:])

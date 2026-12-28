"""Prints, saves and compares the reports of audit-widget.js. Called by audit.sh."""
import json
import re
import sys

LABELS = {"lcp": "LCP", "inp": "INP", "cls": "CLS", "fcp": "FCP", "ttfb": "TTFB", "blocking": "Blocking"}


def show(key, value):
    if value is None:
        return "not measured"
    if key == "cls":
        return f"{value:.3f}"
    return f"{value / 1000:.2f} s" if value >= 1000 else f"{value} ms"


def read(path):
    try:
        with open(path) as file:
            return json.load(file)
    except (OSError, ValueError) as error:
        sys.exit(f"error: cannot read the report: {error}")


def change_text(route):
    change = route["change"]
    ms = lambda value: "not measured" if value is None else show("lcp", value)
    yield (
        f"    change ({change['kind']}{', route ' + route['route'] if route['route'] else ''}): content {ms(change['content'])}"
        + (f" on {change['contentWhere']}" if change["contentWhere"] else "")
        + f"; first paint {ms(change['first'])}" + (f"; router done {ms(change['resolved'])}" if change["resolved"] is not None else "")
    )
    if change.get("loading"):
        until = change["loading"]["until"]
        yield f"    loading marks {'still on the screen when the reading ended' if until is None else 'on the screen until ' + show('lcp', until)}"
    for step in change["steps"]:
        yield f"    step: {step['route']} {step['step']} from {step['from']} to {'still running' if step['to'] is None else step['to']} ms"
    if change["preloaded"]:
        yield f"    preloaded: {', '.join(change['preloaded'])}"
    yield f"    code {change['codeFiles']} files, {change['codeKb']} kB; {change['requests']} requests, {change['inARow']} in a row at most"
    if change["title"]:
        yield f"    after: title {change['title']}; focus on {change['focus']}; page scrolled {change['scroll']} px"


def route_text(route):
    inp = "none" if route["inp"] is None else f"{route['inp']} ms"
    yield f"route: {route['path']} — slowest interaction {inp}, CLS {route['cls']}, {route['longTasks']} long tasks, {route['commits']} commits"
    if route["change"]:
        yield from change_text(route)


def router_text(router):
    if not router:
        yield "router: none found on the page"
        return
    if router["list"] is None:
        yield f"router: {router['name']} {router['version']}; it does not list its routes"
        return
    pages = [route for route in router["list"] if route["page"]]
    yield f"router: {router['name']}; {len(pages)} pages, {sum(route['split'] for route in pages)} with their own code; preload {router['preload']}"


def text(report):
    yield f"page: {report['page']}; {report['viewport']}; {report['at']}"
    yield "metrics: " + "; ".join(
        f"{LABELS[key]} {show(key, metric['value'])}" + (f" ({metric['rating']})" if metric["value"] is not None else "")
        for key, metric in report["metrics"].items()
    )
    if report["lcp"]:
        lcp = report["lcp"]
        yield f"LCP element: {lcp['where']}" + (f"; file {lcp['file']}" if lcp["file"] else "; text")
        yield "LCP parts: " + "; ".join(f"{part['name']} {part['ms']} ms ({part['share']}%, guide {part['target']}%)" for part in lcp["parts"] or [])
    if report["inp"]:
        inp = report["inp"]
        yield f"INP: {inp['event']} on {inp['where'] or 'an element that is gone'} at {inp['route']}; wait {inp['wait']}, handlers {inp['handlers']}, to paint {inp['paint']} ms"
    for shift in report["shifts"]:
        yield f"shift: {shift['value']} {shift['where']}"
    yield f"long tasks: {report['longTasks']['count']}, longest {report['longTasks']['longest']} ms"
    for script in report["scripts"]:
        yield f"script: {script['ms']} ms, {script['times']}x, forced layout {script['layout']} ms — {script['where']} — {script['invoker']}"
    weight = report["weight"]
    yield (
        f"weight: {weight['requests']} requests, {weight['transferKb']} kB transferred; {weight['scripts']} scripts, "
        f"{weight['scriptKb']} kB unpacked; {weight['elements']} elements"
    )
    if weight["noSize"]:
        yield f"limit: {weight['noSize']} files from other hosts hide their size, so the kB above are less than the real ones"
    if weight["otherHosts"]:
        yield "other hosts: " + ", ".join(weight["otherHosts"])
    if report["react"]:
        react = report["react"]
        commits = "commits not counted" if react["commits"] is None else f"{react['commits']} commits, {react['idleCommits']} while idle"
        slowest = f", slowest {react['slowestCommit']} ms" if react["slowestCommit"] else ""
        yield f"react: {react['version']}, {react['build']} build; {commits}{slowest}"
    if report["router"]:
        yield from router_text(report["router"])
    for route in report["routes"]:
        yield from route_text(route)
    for name, score in report["scores"].items():
        yield f"score: {name} {score}"
    for check in report["checks"]:
        yield f"{check['level']}: {check['area']}/{check['id']} ({check['topic']}) — {check['what']} — {check['count']}"
        for item in check["items"]:
            yield "    " + " — ".join(part for part in (item["where"], item["note"]) if part)
    for limit in report["limits"]:
        yield f"limit: {limit}"
    yield f"widget: {report['cost']} ms of its own in checks"


def compare(before, after):
    if before["page"] != after["page"] or before["viewport"] != after["viewport"]:
        yield f"warning: not the same page or window: {before['page']} {before['viewport']} / {after['page']} {after['viewport']}"
    builds = [(report["react"] or {}).get("build") for report in (before, after)]
    if builds[0] != builds[1]:
        yield f"warning: not the same React build: {builds[0]} / {builds[1]}"
    yield "| Metric | Before | After |"
    yield "| --- | --- | --- |"
    for key, label in LABELS.items():
        cells = [report["metrics"][key] for report in (before, after)]
        yield f"| {label} | " + " | ".join(show(key, cell["value"]) + (f" ({cell['rating']})" if cell["value"] is not None else "") for cell in cells) + " |"
    counts = [{f"{check['area']}/{check['id']}": check["count"] for check in report["checks"]} for report in (before, after)]
    for name in sorted(counts[0].keys() | counts[1].keys()):
        old, new = counts[0].get(name, 0), counts[1].get(name, 0)
        if old != new:
            yield f"| {name} | {old} | {new} |"


def answer_of(answer):
    """What a script in the page returned: browser.sh prints it as a JSON string in a block."""
    found = re.search(r"\x60{3}json\n(.*?)\n\x60{3}", answer, re.S)
    value = json.loads(found.group(1)) if found else answer.strip()
    try:
        return json.loads(value)
    except (TypeError, ValueError):
        sys.exit(f"error: no report: {str(value)[:500]}")


def main():
    command = sys.argv[1]
    if command == "metrics":
        print(json.dumps({key: metric["value"] for key, metric in read(sys.argv[2])["metrics"].items()}))
        return
    if command == "link":
        for line in sys.stdin:
            found = re.search(r'uid=(\S+) link .*url="https?://[^/"]+([^"?#]*)', line)
            if found and (found.group(2) or "/") == sys.argv[2].split("?")[0]:
                print(found.group(1))
                break
        return
    if command == "compare":
        print("\n".join(compare(read(sys.argv[2]), read(sys.argv[3]))))
        return
    report = answer_of(sys.stdin.read())
    if command == "change":
        asked = sys.argv[2].split("?")[0].rstrip("/")
        if report["path"].rstrip("/") != asked:
            print(f"asked for {asked or '/'}, sent to {report['path']}")
        print("\n".join(route_text(report)))
        return
    if command == "routes":
        print("\n".join(router_text(report)))
        for route in (report or {}).get("list") or []:
            marks = [name for name in ("split", "guard", "loader", "search", "error", "pending") if route[name]]
            print(f"{'page  ' if route['page'] else 'layout'} {route['path']} ({route['id']}) — {', '.join(marks) or 'nothing of its own'}")
        return
    if sys.argv[2] != "-":
        with open(sys.argv[2], "w") as file:
            json.dump(report, file, indent=2)
        print(f"saved: {sys.argv[2]}")
    print("\n".join(text(report)))


main()

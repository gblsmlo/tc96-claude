#!/usr/bin/env python3
"""Say which TanStack Form, Zod and React each project uses.

Usage: python3 tsf_version.py <file-or-folder> [...]

For each path, the project is the folder of the nearest package.json that
names @tanstack/react-form (walking up), else the nearest package.json.
Prints one line per project:

    <project>: @tanstack/react-form <version> (<source>); @tanstack/form-core <version> (<source>); zod <version> (<source>); react <version> (<source>) -> <status>

A version comes from node_modules/<name>/package.json found walking up from
the project, else from the nearest lockfile (bun.lock, package-lock.json,
pnpm-lock.yaml, yarn.lock), else from the range in the project's
package.json. @tanstack/form-core is printed only when the project's
package.json names it. A package found nowhere prints "missing".

Status: "ok" (react-form 1.x resolved), "v2" (react-form 2.x, outside this
skill), "missing" (react-form found nowhere), "unknown" (a catalog: range,
no version, or two majors in the lockfile with no range to decide).

Exit codes: 0 every project is "ok", 1 at least one project is not,
2 wrong arguments or a path that does not exist. Needs Python 3.8+.
Changes nothing.
"""
import json
import os
import re
import sys

LOCKS = ("bun.lock", "package-lock.json", "pnpm-lock.yaml", "yarn.lock")
MAIN = "@tanstack/react-form"
CORE = "@tanstack/form-core"
DEP_KEYS = ("dependencies", "devDependencies", "peerDependencies")


def parents(start):
    d = os.path.abspath(start if os.path.isdir(start) else os.path.dirname(start))
    while True:
        yield d
        up = os.path.dirname(d)
        if up == d:
            return
        d = up


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return None


def load_pkg(folder):
    text = read(os.path.join(folder, "package.json"))
    if text is None:
        return None
    try:
        return json.loads(text)
    except ValueError:
        return {}


def range_in(pkg, name):
    for key in DEP_KEYS:
        rng = (pkg.get(key) or {}).get(name)
        if rng:
            return rng
    return None


def project_of(path):
    nearest = None
    for d in parents(path):
        pkg = load_pkg(d)
        if pkg is None:
            continue
        if nearest is None:
            nearest = d
        if range_in(pkg, MAIN):
            return d
    return nearest


def from_lock(path, text, name):
    base = os.path.basename(path)
    esc = re.escape(name)
    if base == "package-lock.json":
        try:
            pkgs = json.loads(text).get("packages", {})
        except ValueError:
            return []
        return [v.get("version") for k, v in pkgs.items()
                if (k == "node_modules/" + name or k.endswith("/node_modules/" + name)) and v.get("version")]
    if base == "bun.lock":
        return re.findall(r'"%s":\s*\[\s*"%s@([0-9][^"]*)"' % (esc, esc), text)
    if base == "pnpm-lock.yaml":
        return re.findall(r"(?m)^\s+['\"]?/?%s[@/]([0-9][^:(\s'\"]*)" % esc, text)
    if base == "yarn.lock":
        return re.findall(r'(?m)^"?%s@[^\n]*:\n\s+version:?\s+"?([0-9][^"\s]*)' % esc, text)
    return []


def major(version):
    if not version or version.startswith("catalog:"):
        return None
    m = re.search(r"(\d+)\.", version)
    return m.group(1) if m else None


def resolve(project, name):
    """Return (version_or_range, source) or (None, reason)."""
    for d in parents(project):
        pkg = read(os.path.join(d, "node_modules", name, "package.json"))
        if pkg:
            try:
                return json.loads(pkg)["version"], "node_modules"
            except (ValueError, KeyError):
                pass
    rng = range_in(load_pkg(project) or {}, name)
    for d in parents(project):
        for lock in LOCKS:
            p = os.path.join(d, lock)
            text = read(p)
            if text is None:
                continue
            versions = sorted(set(v for v in from_lock(p, text, name) if v))
            majors = {major(v) for v in versions}
            if len(majors) == 1:
                return versions[-1], p
            if len(majors) > 1:
                if rng and major(rng):
                    picked = [v for v in versions if major(v) == major(rng)]
                    if picked:
                        return picked[-1], "%s (lockfile has %s)" % (p, ", ".join(versions))
                return None, "%s has several majors: %s" % (p, ", ".join(versions))
    if rng:
        return rng, os.path.join(project, "package.json")
    return None, "missing"


def describe(project):
    parts = []
    status = "ok"
    names = [MAIN]
    if range_in(load_pkg(project) or {}, CORE):
        names.append(CORE)
    names += ["zod", "react"]
    for name in names:
        version, source = resolve(project, name)
        if version is None:
            parts.append("%s %s" % (name, source))
        else:
            parts.append("%s %s (%s)" % (name, version, source))
        if name == MAIN:
            if version is None:
                status = "missing" if source == "missing" else "unknown"
            elif major(version) == "1":
                status = "ok"
            elif major(version) == "2":
                status = "v2"
            else:
                status = "unknown"
    return "; ".join(parts), status


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 2
    missing = [p for p in argv if not os.path.exists(p)]
    if missing:
        print("not found: %s" % ", ".join(missing), file=sys.stderr)
        return 2
    statuses = {}
    for target in argv:
        project = project_of(target)
        key = project or os.path.abspath(target)
        if key in statuses:
            continue
        if project is None:
            print("%s: no package.json above this path -> missing" % key)
            statuses[key] = "missing"
            continue
        line, status = describe(project)
        print("%s: %s -> %s" % (project, line, status))
        statuses[key] = status
    bad = sum(1 for s in statuses.values() if s != "ok")
    print("%d project(s), %d not ok" % (len(statuses), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

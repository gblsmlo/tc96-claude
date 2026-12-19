#!/usr/bin/env python3
"""Say which react-hook-form, @hookform/resolvers, zod and react a project uses.

Usage: python3 rhf_version.py <file-or-folder> [...]

Each path is mapped to its project: the folder of the nearest package.json,
walking up. For each project, prints one line

    <project>: react-hook-form <v> (<source>); @hookform/resolvers <v> (<source>); zod <v> (<source>); react <v> (<source>)

A version comes from, in order: node_modules/<package>/package.json found
walking up from the project; the nearest lockfile (bun.lock,
package-lock.json, pnpm-lock.yaml, yarn.lock), where two versions are
narrowed by the major of the package.json range; the range in the nearest
package.json that names the package. A package found nowhere prints
"not installed"; a range it cannot read ("catalog:", "workspace:") or a
lockfile with several majors prints "unknown". Then a summary line.

Exit codes: 0 every project resolved react-hook-form and react; 1 at least
one project has react-hook-form or react "not installed" or "unknown";
2 wrong arguments or a path that does not exist. Needs Python 3.8+.
Changes nothing.
"""
import json
import os
import re
import sys

PACKAGES = ("react-hook-form", "@hookform/resolvers", "zod", "react")
REQUIRED = ("react-hook-form", "react")
LOCKS = ("bun.lock", "package-lock.json", "pnpm-lock.yaml", "yarn.lock")
DEP_KEYS = ("dependencies", "devDependencies", "peerDependencies")


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return None


def parents(start):
    d = os.path.abspath(start if os.path.isdir(start) else os.path.dirname(start))
    while True:
        yield d
        up = os.path.dirname(d)
        if up == d:
            return
        d = up


def project_of(path):
    for d in parents(path):
        if os.path.isfile(os.path.join(d, "package.json")):
            return d
    return None


def nearest_range(project, name):
    for d in parents(project):
        text = read(os.path.join(d, "package.json"))
        if not text:
            continue
        try:
            pkg = json.loads(text)
        except ValueError:
            continue
        for key in DEP_KEYS:
            rng = (pkg.get(key) or {}).get(name)
            if rng:
                return rng, os.path.join(d, "package.json")
    return None


def from_lock(path, text, name):
    base = os.path.basename(path)
    esc = re.escape(name)
    if base == "package-lock.json":
        try:
            pkgs = json.loads(text).get("packages", {})
        except ValueError:
            return []
        return [v.get("version") for k, v in pkgs.items()
                if k.endswith("node_modules/" + name) and v.get("version")]
    if base == "bun.lock":
        return re.findall(r'"%s":\s*\[\s*"%s@([0-9][^"]*)"' % (esc, esc), text)
    if base == "pnpm-lock.yaml":
        return re.findall(r"(?m)^\s+'?/?%s@([0-9][^:(\s'\"]*)" % esc, text)
    if base == "yarn.lock":
        return re.findall(r'(?m)^"?%s@[^\n]*:\n\s+version:?\s+"?([0-9][^"\s]*)' % esc, text)
    return []


def major(v):
    m = re.search(r"(\d+)", v or "")
    return m.group(1) if m else None


def resolve(project, name):
    """Return (version or None, source, status) with status ok | unknown | missing."""
    for d in parents(project):
        pkg = read(os.path.join(d, "node_modules", name, "package.json"))
        if pkg:
            try:
                return json.loads(pkg)["version"], os.path.join(d, "node_modules", name), "ok"
            except (ValueError, KeyError):
                pass
    rng = nearest_range(project, name)
    for d in parents(project):
        for lock in LOCKS:
            p = os.path.join(d, lock)
            text = read(p)
            if text is None:
                continue
            versions = sorted(set(from_lock(p, text, name)))
            if not versions:
                continue
            majors = {major(v) for v in versions}
            if len(majors) == 1:
                return versions[-1], p, "ok"
            if rng and major(rng[0]) in majors and not rng[0].startswith(("catalog:", "workspace:")):
                pick = [v for v in versions if major(v) == major(rng[0])]
                return pick[-1], "%s (narrowed by %s)" % (p, rng[1]), "ok"
            return None, "%s has several: %s" % (p, ", ".join(versions)), "unknown"
    if rng:
        if rng[0].startswith(("catalog:", "workspace:")) or not major(rng[0]):
            return None, '"%s" in %s' % (rng[0], rng[1]), "unknown"
        return rng[0], rng[1], "ok"
    return None, "not installed", "missing"


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 2
    missing = [p for p in argv if not os.path.exists(p)]
    if missing:
        print("not found: %s" % ", ".join(missing), file=sys.stderr)
        return 2
    projects = []
    for p in argv:
        proj = project_of(p)
        if proj is None:
            print("%s: no package.json above this path" % os.path.abspath(p))
            projects.append(None)
        elif proj not in projects:
            projects.append(proj)
    failed = 0
    for proj in projects:
        if proj is None:
            failed += 1
            continue
        parts = []
        bad = False
        for name in PACKAGES:
            version, source, status = resolve(proj, name)
            if status == "ok":
                parts.append("%s %s (%s)" % (name, version, source))
            elif status == "missing":
                parts.append("%s not installed" % name)
            else:
                parts.append("%s unknown (%s)" % (name, source))
            if name in REQUIRED and status != "ok":
                bad = True
        failed += bad
        print("%s: %s" % (proj, "; ".join(parts)))
    print("%d project(s), %d without a resolved react-hook-form or react" % (len(projects), failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

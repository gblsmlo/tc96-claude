#!/usr/bin/env python3
"""Say which Drizzle line each project is on: 0.x or 1.x.

Usage: python3 drizzle_version.py <file-or-folder> [...]

A project is the folder of a package.json. A file argument resolves to the
nearest package.json above it. A folder argument reports every package.json
under it that lists a Drizzle package or a driver, else the nearest one above
it. For each project, prints

    <project>: line <0.x|1.x|unknown> (drizzle-orm <version> from <source>);
    drizzle-kit <version> from <source>; drizzle-zod <...>; drivers: <...>

Each version comes from node_modules/<package>/package.json found walking up
from the project, else the nearest lockfile (bun.lock, package-lock.json,
pnpm-lock.yaml, yarn.lock), else the range in the nearest package.json that
lists it. The line is the major of drizzle-orm (0 is 0.x, 1 is 1.x, the tags
"rc" and "beta" are 1.x).

Exit codes: 0 every project resolved, 1 at least one project is "unknown",
2 wrong arguments or a path that does not exist. Needs Python 3.8+.
Changes nothing.
"""
import json
import os
import re
import sys

SKIP_DIRS = {"node_modules", ".git", ".claude", ".worktrees", "dist", "build", ".next", ".turbo", "coverage"}
LOCKS = ("bun.lock", "package-lock.json", "pnpm-lock.yaml", "yarn.lock")
CORE = ("drizzle-orm", "drizzle-kit", "drizzle-zod")
DRIVERS = ("pg", "postgres", "@electric-sql/pglite", "@neondatabase/serverless", "@vercel/postgres",
           "@aws-sdk/client-rds-data", "pg-native", "mysql2", "better-sqlite3", "@libsql/client", "gel")
DEP_KEYS = ("dependencies", "devDependencies", "peerDependencies", "optionalDependencies")


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return None


def load_json(path):
    text = read(path)
    if text is None:
        return None
    try:
        return json.loads(text)
    except ValueError:
        return None


def parents(start):
    d = os.path.abspath(start if os.path.isdir(start) else os.path.dirname(start))
    while True:
        yield d
        up = os.path.dirname(d)
        if up == d:
            return
        d = up


def deps_of(pkg):
    out = {}
    for key in DEP_KEYS:
        out.update((pkg or {}).get(key) or {})
    return out


def nearest_project(path):
    for d in parents(path):
        if os.path.isfile(os.path.join(d, "package.json")):
            return d
    return None


def projects_for(target):
    if os.path.isfile(target):
        p = nearest_project(target)
        return [p] if p else []
    found = []
    for root, dirs, names in os.walk(target):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        if "package.json" in names:
            deps = deps_of(load_json(os.path.join(root, "package.json")))
            if any(n in deps for n in CORE + DRIVERS):
                found.append(os.path.abspath(root))
    if found:
        return found
    p = nearest_project(target)
    return [p] if p else []


def from_lock(path, text, name):
    base = os.path.basename(path)
    q = re.escape(name)
    if base == "package-lock.json":
        try:
            pkgs = json.loads(text).get("packages", {})
        except ValueError:
            return []
        return [v.get("version") for k, v in pkgs.items()
                if (k == "node_modules/" + name or k.endswith("/node_modules/" + name)) and v.get("version")]
    if base == "bun.lock":
        return re.findall(r'"%s":\s*\[\s*"%s@([0-9][^"]*)"' % (q, q), text)
    if base == "pnpm-lock.yaml":
        return re.findall(r"(?m)^\s+['\"]?/?%s@([0-9][^:(\s'\"]*)" % q, text)
    if base == "yarn.lock":
        return re.findall(r'(?m)^"?%s@[^\n]*:\n\s+version:?\s+"?([0-9][^"\s]*)' % q, text)
    return []


def major(version):
    if not version:
        return None
    if version.strip() in ("rc", "beta"):
        return "1"
    if version.startswith(("catalog:", "workspace:", "latest")):
        return None
    m = re.search(r"(\d+)\.", version)
    if m:
        return m.group(1)
    m = re.search(r"(\d+)", version)
    return m.group(1) if m else None


def vkey(version):
    nums = [int(n) for n in re.findall(r"\d+", version.split("-")[0])[:3]]
    return nums + [0] * (3 - len(nums)), "-" not in version, version


def nearest_range(project, name):
    for d in parents(project):
        rng = deps_of(load_json(os.path.join(d, "package.json"))).get(name)
        if rng:
            return rng, os.path.join(d, "package.json")
    return None


def resolve(project, name):
    """Return (version_or_range, source) or (None, reason)."""
    for d in parents(project):
        pkg = load_json(os.path.join(d, "node_modules", name, "package.json"))
        if pkg and pkg.get("version"):
            return pkg["version"], os.path.join(d, "node_modules", name)
    rng = nearest_range(project, name)
    for d in parents(project):
        for lock in LOCKS:
            p = os.path.join(d, lock)
            text = read(p)
            if text is None:
                continue
            versions = sorted(set(from_lock(p, text, name)), key=vkey)
            if not versions:
                continue
            majors = {major(v) for v in versions}
            if len(majors) == 1:
                return versions[-1], p
            want = major(rng[0]) if rng else None
            matching = [v for v in versions if major(v) == want]
            if matching:
                return matching[-1], "%s (lockfile has %s)" % (p, ", ".join(versions))
            return None, "%s has several majors: %s" % (p, ", ".join(versions))
    if rng:
        return rng
    return None, "not found"


def describe(name, version, source):
    if version is None and source == "not found":
        return "%s not found" % name
    if version is None:
        return "%s unknown (%s)" % (name, source)
    return "%s %s from %s" % (name, version, source)


def report(project):
    version, source = resolve(project, "drizzle-orm")
    m = major(version)
    line = {"0": "0.x", "1": "1.x"}.get(m, "unknown")
    parts = ["line %s (%s)" % (line, describe("drizzle-orm", version, source))]
    for name in ("drizzle-kit", "drizzle-zod"):
        v, s = resolve(project, name)
        if name == "drizzle-zod" and v is None and s == "not found":
            continue
        parts.append(describe(name, v, s))
    listed = deps_of(load_json(os.path.join(project, "package.json")))
    drivers = [describe(n, *resolve(project, n)) for n in DRIVERS if n in listed]
    parts.append("drivers: " + (", ".join(drivers) if drivers else "none listed"))
    return line, "%s: %s" % (project, "; ".join(parts))


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 2
    missing = [p for p in argv if not os.path.exists(p)]
    if missing:
        print("not found: %s" % ", ".join(missing), file=sys.stderr)
        return 2
    seen = []
    for target in argv:
        for p in projects_for(target):
            if p not in seen:
                seen.append(p)
    unknown = 0
    for p in seen:
        line, text = report(p)
        unknown += line == "unknown"
        print(text)
    if not seen:
        print("no package.json found above %s" % ", ".join(argv))
        unknown = 1
    print("%d project(s), %d unknown" % (len(seen), unknown))
    return 1 if unknown else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

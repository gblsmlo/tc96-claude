#!/usr/bin/env python3
"""Say which Zod API each file uses: 3 or 4.

Usage: python3 zod_version.py <file-or-folder> [...]

For each .ts/.tsx/.mts/.cts/.js/.jsx/.mjs/.cjs file that imports zod, prints

    <file>: api <3|4|unknown> (import "<specifier>"; zod <version> from <source>)

The import specifier decides first ("zod/v3" is Zod 3; "zod/v4", "zod/mini",
"zod/v4-mini" and "zod/v4/core" are Zod 4; "zod/compile" and the locale
entries are set aside, and a file that imports only them is Zod 4). A bare "zod" takes the major of
the installed package: node_modules/zod/package.json found walking up from
the file, else the lockfile of the nearest project (bun.lock,
package-lock.json, pnpm-lock.yaml, yarn.lock), else the "zod" range in the
nearest package.json. Files that do not import zod are skipped.

Exit codes: 0 every file resolved, 1 at least one file is "unknown",
2 wrong arguments or a path that does not exist. Needs Python 3.8+.
Changes nothing.
"""
import json
import os
import re
import sys

EXTS = (".ts", ".tsx", ".mts", ".cts", ".js", ".jsx", ".mjs", ".cjs")
SKIP_DIRS = {"node_modules", ".git", ".claude", ".worktrees", "dist", "build", ".next", ".turbo", "coverage"}
IMPORT_RE = re.compile(r"""(?:from\s*|import\s*\(\s*|require\s*\(\s*|import\s+)["'](zod(?:/[\w./-]+)?)["']""")
V4_PATHS = {"zod/v4", "zod/mini", "zod/v4-mini", "zod/v4/core"}
NEUTRAL = ("zod/compile", "zod/locales", "zod/v4/locales")
LOCKS = ("bun.lock", "package-lock.json", "pnpm-lock.yaml", "yarn.lock")


def files_under(path):
    if os.path.isfile(path):
        yield path
        return
    for root, dirs, names in os.walk(path):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for n in names:
            if n.endswith(EXTS) and not n.endswith(".d.ts"):
                yield os.path.join(root, n)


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


def from_lock(path, text):
    name = os.path.basename(path)
    if name == "package-lock.json":
        try:
            pkgs = json.loads(text).get("packages", {})
        except ValueError:
            return []
        return [v.get("version") for k, v in pkgs.items()
                if k.endswith("node_modules/zod") and v.get("version")]
    if name == "bun.lock":
        return re.findall(r'"zod":\s*\[\s*"zod@([0-9][^"]*)"', text)
    if name == "pnpm-lock.yaml":
        return re.findall(r"(?m)^\s+/?zod@([0-9][^:(\s'\"]*)", text)
    if name == "yarn.lock":
        return re.findall(r'(?m)^"?zod@[^\n]*:\n\s+version:?\s+"?([0-9][^"\s]*)', text)
    return []


def resolve_installed(file_path):
    """Return (version_or_range, source) for the bare "zod" specifier."""
    for d in parents(file_path):
        pkg = read(os.path.join(d, "node_modules", "zod", "package.json"))
        if pkg:
            try:
                return json.loads(pkg)["version"], os.path.join(d, "node_modules/zod")
            except (ValueError, KeyError):
                pass
    for d in parents(file_path):
        for lock in LOCKS:
            p = os.path.join(d, lock)
            text = read(p)
            if text is None:
                continue
            versions = sorted(set(from_lock(p, text)))
            majors = {v.split(".")[0] for v in versions}
            if len(majors) == 1:
                return versions[-1], p
            if len(majors) > 1:
                rng = nearest_range(file_path)
                if rng:
                    return rng[0], "%s (lockfile has %s)" % (rng[1], ", ".join(versions))
                return None, "%s has several majors: %s" % (p, ", ".join(versions))
    rng = nearest_range(file_path)
    return rng if rng else (None, "no node_modules/zod, lockfile entry or package.json range")


def nearest_range(file_path):
    for d in parents(file_path):
        text = read(os.path.join(d, "package.json"))
        if not text:
            continue
        try:
            pkg = json.loads(text)
        except ValueError:
            continue
        for key in ("dependencies", "devDependencies", "peerDependencies"):
            rng = (pkg.get(key) or {}).get("zod")
            if rng:
                return rng, os.path.join(d, "package.json")
    return None


def major_of(version):
    m = re.search(r"(\d+)\.", version or "")
    if version and version.startswith("catalog:"):
        return None
    return m.group(1) if m else None


def classify(path):
    text = read(path) or ""
    found = sorted(set(IMPORT_RE.findall(text)))
    if not found:
        return None
    # Locales and "zod/compile" ship only with Zod 4 but sit next to a bare "zod"
    # import, so they must not turn that file into "mixed imports".
    specs = [s for s in found if not s.startswith(NEUTRAL)]
    if not specs:
        return "4", 'import "%s"' % found[0]
    if "zod/v3" in specs and not (set(specs) & V4_PATHS) and "zod" not in specs:
        return "3", 'import "zod/v3"'
    if set(specs) & V4_PATHS and "zod" not in specs and "zod/v3" not in specs:
        return "4", 'import "%s"' % sorted(set(specs) & V4_PATHS)[0]
    if "zod" in specs and len(specs) == 1:
        version, source = resolve_installed(path)
        major = major_of(version)
        if major in ("3", "4"):
            return major, 'import "zod"; zod %s from %s' % (version, source)
        return "unknown", 'import "zod"; %s' % (source if version is None else "%s from %s" % (version, source))
    return "unknown", "mixed imports: %s" % ", ".join(specs)


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 2
    missing = [p for p in argv if not os.path.exists(p)]
    if missing:
        print("not found: %s" % ", ".join(missing), file=sys.stderr)
        return 2
    unknown = 0
    seen = 0
    for target in argv:
        for f in files_under(target):
            r = classify(f)
            if r is None:
                continue
            seen += 1
            api, why = r
            unknown += api == "unknown"
            print("%s: api %s (%s)" % (f, api, why))
    print("%d file(s) import zod, %d unknown" % (seen, unknown))
    return 1 if unknown else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

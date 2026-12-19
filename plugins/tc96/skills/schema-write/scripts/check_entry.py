#!/usr/bin/env python3
"""Check that a contract entry reaches only Zod.

Usage: check_entry.py [--allow SPECIFIER ...] CONTRACT_FILE [...]

Follows every relative import, export-from, dynamic import and require from
each file, and prints one line per bare specifier that is not `zod`, a
`zod/` subpath or an --allow value. Comments are skipped; an import written
inside a string literal is still read. Exit 0: clean. Exit 1: at least one
finding. Exit 2: wrong arguments or a file that does not exist.
"""
import argparse
import os
import re
import sys

SPECIFIER = re.compile(
    r"""(?:\bimport\s+(?:type\s+)?(?:[\w*{}\s,$]+\s+from\s+)?|\bexport\s+(?:type\s+)?[\w*{}\s,$]+\s+from\s+|\bimport\s*\(\s*|\brequire\s*\(\s*)['"]([^'"]+)['"]"""
)
COMMENT = re.compile(r"/\*.*?\*/|(?<![:\w'\"])//[^\n]*", re.S)
EXTENSIONS = ("", ".ts", ".tsx", ".mts", ".cts", ".d.ts", ".js", "/index.ts", "/index.tsx")
JS_TO_TS = {".js": (".ts", ".tsx"), ".jsx": (".tsx",), ".mjs": (".mts",), ".cjs": (".cts",)}


def blank(match):
    return re.sub(r"[^\n]", " ", match.group(0))


def resolve(base_dir, specifier):
    stems = [specifier]
    root, ext = os.path.splitext(specifier)
    stems += [root + ts for ts in JS_TO_TS.get(ext, ())]
    for stem in stems:
        for suffix in EXTENSIONS:
            candidate = os.path.normpath(os.path.join(base_dir, stem + suffix))
            if os.path.isfile(candidate):
                return candidate
    return None


def allowed(specifier, allow):
    return specifier == "zod" or specifier.startswith("zod/") or specifier in allow


def main():
    parser = argparse.ArgumentParser(add_help=True)
    parser.add_argument("--allow", action="append", default=[])
    parser.add_argument("files", nargs="+")
    args = parser.parse_args()

    pending = []
    for path in args.files:
        if not os.path.isfile(path):
            print(f"{path}: not a file", file=sys.stderr)
            return 2
        pending.append(os.path.abspath(path))

    seen, findings = set(), 0
    while pending:
        path = pending.pop()
        if path in seen:
            continue
        seen.add(path)
        with open(path, encoding="utf-8") as handle:
            text = COMMENT.sub(blank, handle.read())
        for match in SPECIFIER.finditer(text):
            specifier = match.group(1)
            number = text.count("\n", 0, match.start(1)) + 1
            if specifier.startswith("."):
                target = resolve(os.path.dirname(path), specifier)
                if target is None:
                    print(f"{path}:{number}: cannot resolve \"{specifier}\"")
                    findings += 1
                else:
                    pending.append(target)
            elif not allowed(specifier, args.allow):
                print(f"{path}:{number}: imports \"{specifier}\": not zod or --allow")
                findings += 1

    print(f"{len(seen)} file(s) read, {findings} finding(s)")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())

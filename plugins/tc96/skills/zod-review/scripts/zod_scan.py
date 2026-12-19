#!/usr/bin/env python3
"""Scan files that import zod for the patterns the zod-review checklist names.

Usage: python3 zod_scan.py <file-or-folder> [...]

Each file's API (3 or 4) comes from zod/scripts/zod_version.py, so a
Zod 3 form is reported only in a Zod 4 file. Prints one line per finding:

    <file>:<line>: <ZOD-ID> <high|candidate> <message>

then "N findings (H high, C candidate) in F file(s)". A "high" line is a
match the code cannot mean otherwise; a "candidate" is a place to read, a
finding only when the code confirms it.

Exit codes: 0 no finding, 1 at least one finding, 2 wrong arguments or a
path that does not exist. Needs Python 3.8+. Changes nothing.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "zod", "scripts"))
import zod_version  # noqa: E402

FORMATS = ("email|url|uuid|guid|cuid|cuid2|ulid|nanoid|emoji|base64|base64url|jwt|e164|"
           "ip|ipv4|ipv6|cidr|cidrv4|cidrv6|datetime|date|time|duration")
CALL = r"\((?:[^()]|\([^()]*\))*\)"

# (rule id, level, regex, message, applies to api)
PATTERNS = [
    ("ZOD-MIGRATE-01", "high", re.compile(r"z\.string\(\)(?:\s*\.\w+" + CALL + r")*?\s*\.(?:" + FORMATS + r")\("),
     "string format as a method; use the top-level form (z.email(), z.iso.datetime())", {"4"}),
    ("ZOD-MIGRATE-02", "high", re.compile(r"z\.nativeEnum\("),
     "z.nativeEnum is deprecated; pass the enum to z.enum()", {"4"}),
    ("ZOD-MIGRATE-03", "high", re.compile(r"\b(?:required_error|invalid_type_error|errorMap)\s*:"),
     "Zod 3 error key; Zod 4 ignores it at runtime, use error", {"4"}),
    ("ZOD-MIGRATE-04", "candidate", re.compile(r"\.(?:merge|passthrough|deepPartial)\("),
     "removed or deprecated object API (merge, passthrough, deepPartial) if this is a Zod object", {"4"}),
    ("ZOD-MIGRATE-05", "high", re.compile(r"z\.function\(\)\s*\.(?:args|returns)\("),
     "Zod 3 function builder; use z.function({ input, output })", {"4"}),
    ("ZOD-ERROR-02", "candidate", re.compile(r"\b\w*(?:err|Err|error|Error|issues)\w*\.(?:format|flatten)\(\)"),
     "deprecated ZodError formatter; use z.flattenError or z.treeifyError", {"4"}),
    ("ZOD-ERROR-03", "high", re.compile(r"\breportInput\s*:\s*true"),
     "reportInput puts raw input into issues", {"4"}),
    ("ZOD-SCHEMA-03", "high", re.compile(r"z\.coerce\.boolean\("),
     'z.coerce.boolean() turns "false" into true', {"3", "4"}),
]

CALLBACK_OPEN = re.compile(r"\.(?:refine|superRefine|transform|check|overwrite)\(|z\.preprocess\(")
ASYNC_CALLBACK = re.compile(r"\.(?:refine|superRefine|transform|check)\(\s*async\b")
SYNC_PARSE = re.compile(r"\.(?:parse|safeParse|decode|safeDecode|encode|safeEncode)\(")
STRING_OR_COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/|`(?:\\.|[^`\\])*`|\"(?:\\.|[^\"\\\n])*\"|'(?:\\.|[^'\\\n])*'", re.S)


def blank(text):
    """Replace comments and string bodies with spaces, keeping offsets and newlines."""
    def keep(m):
        s = m.group(0)
        if s.startswith(("//", "/*")):
            return re.sub(r"[^\n]", " ", s)
        return s[0] + re.sub(r"[^\n]", " ", s[1:-1]) + s[-1]
    return STRING_OR_COMMENT.sub(keep, text)


def line_of(text, offset):
    return text.count("\n", 0, offset) + 1


def throws_in_callbacks(code):
    """Yield offsets of `throw` inside refine/superRefine/transform/check/overwrite/preprocess calls."""
    for m in CALLBACK_OPEN.finditer(code):
        depth, i = 1, m.end()
        while i < len(code) and depth:
            c = code[i]
            depth += c == "("
            depth -= c == ")"
            i += 1
        for t in re.finditer(r"\bthrow\b", code[m.end():i]):
            yield m.end() + t.start()


def scan(path, api):
    raw = zod_version.read(path) or ""
    code = blank(raw)
    out = []
    for rid, level, rx, msg, apis in PATTERNS:
        if api not in apis:
            continue
        for m in rx.finditer(code):
            out.append((line_of(code, m.start()), rid, level, msg))
    seen = set()
    for off in throws_in_callbacks(code):
        ln = line_of(code, off)
        if ln not in seen:
            seen.add(ln)
            out.append((ln, "ZOD-REFINE-01", "high", "throw inside a refine, transform or preprocess callback"))
    if ASYNC_CALLBACK.search(code):
        for m in SYNC_PARSE.finditer(code):
            out.append((line_of(code, m.start()), "ZOD-PARSE-02", "candidate",
                        "sync parse in a file that declares an async check; use parseAsync if this schema reaches it"))
    return sorted(set(out))


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        return 2
    missing = [p for p in argv if not os.path.exists(p)]
    if missing:
        print("not found: %s" % ", ".join(missing), file=sys.stderr)
        return 2
    total = high = files = 0
    for target in argv:
        for f in zod_version.files_under(target):
            r = zod_version.classify(f)
            if r is None:
                continue
            files += 1
            api = r[0] if r[0] in ("3", "4") else "4"
            for ln, rid, level, msg in scan(f, api):
                total += 1
                high += level == "high"
                print("%s:%d: %s %s %s" % (f, ln, rid, level, msg))
    print("%d findings (%d high, %d candidate) in %d file(s)" % (total, high, total - high, files))
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

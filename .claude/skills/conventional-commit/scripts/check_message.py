#!/usr/bin/env python3
"""Check a commit message against Conventional Commits 1.0.0 (the CC-* rules of the skill).

Usage:
  python3 -I check_message.py --message "feat(api): add user deletion"
  python3 -I check_message.py --file .git/COMMIT_EDITMSG
  git log -1 --format=%B | python3 -I check_message.py
  ... --types feat,fix,chore     # the repository's own type list

Prints ERROR and WARN lines; exits 1 on any ERROR. Lines starting with '#' are ignored, as git does.
"""
import argparse
import re
import sys

TYPES = ["feat", "fix", "docs", "style", "refactor", "perf", "test", "build", "ci", "chore", "revert"]
HEADER_RE = re.compile(r"^(?P<type>[A-Za-z]+)(?:\((?P<scope>[^()]*)\))?(?P<bang>!)?: (?P<desc>.*)$")
FOOTER_RE = re.compile(r"^(?P<token>BREAKING CHANGE|BREAKING-CHANGE|[A-Za-z][A-Za-z0-9-]*)(?P<sep>: | #)(?P<value>.+)$")
# A heuristic, not a grammar: common past and gerund forms that betray a non-imperative description.
NOT_IMPERATIVE = re.compile(
    r"^(added|adds|adding|fixed|fixes|fixing|updated|updates|updating|removed|removes|removing|changed|changes|"
    r"changing|created|creates|creating|implemented|implements|implementing|improved|improves|improving|"
    r"refactored|refactoring|renamed|renaming|moved|moving|deleted|deleting|adjusted|adjusting|corrected|"
    r"correcting|made|making|bumped|bumping|merged|merging|replaced|replacing|introduced|introducing)\b",
    re.IGNORECASE,
)


def check(text, types):
    errors, warns = [], []
    lines = [ln.rstrip() for ln in text.splitlines() if not ln.startswith("#")]
    while lines and not lines[-1]:
        lines.pop()
    if not lines or not lines[0]:
        return ["empty message, or the header is blank"], warns
    header = lines[0]

    m = HEADER_RE.match(header)
    if not m:
        errors.append(f"CC-01 header does not match 'type(scope)!: description': {header!r}")
    else:
        t, scope, bang, desc = m["type"], m["scope"], m["bang"], m["desc"]
        if t.lower() not in types:
            errors.append(f"CC-02 type {t!r} is not one of: {', '.join(types)}")
        elif t != t.lower():
            warns.append(f"CC-02 type {t!r} in uppercase; the convention is lowercase")
        if scope is not None and not scope.strip():
            errors.append("CC-03 empty scope '()': drop the parentheses or name the scope")
        elif scope is not None and scope != scope.strip():
            warns.append(f"CC-03 scope {scope!r} has surrounding spaces")
        if not desc.strip():
            errors.append("CC-01 the description after ': ' is empty")
        else:
            if desc != desc.lstrip():
                errors.append("CC-01 more than one space after ':'")
            if desc.rstrip().endswith("."):
                warns.append("CC-04 the description ends with a period")
            if desc[:1].isupper() and not re.match(r"^[A-Z0-9]{2,}\b", desc):
                warns.append(f"CC-04 the description starts in uppercase: {desc.split()[0]!r}")
            if NOT_IMPERATIVE.match(desc.strip()):
                warns.append(f"CC-04 not imperative: {desc.split()[0]!r} (write 'add', not 'added'/'adds'/'adding')")
        if t.lower() == "revert" and not re.search(r"^(Refs|This reverts commit)\b", text, re.MULTILINE):
            warns.append("revert without a 'Refs: <sha>' footer naming the reverted commit")
    if len(header) > 100:
        errors.append(f"CC-05 header is {len(header)} characters (limit 72, hard stop 100)")
    elif len(header) > 72:
        warns.append(f"CC-05 header is {len(header)} characters (limit 72)")

    if len(lines) > 1 and lines[1]:
        errors.append("CC-06 line 2 must be blank: the body starts after one empty line")

    # Footers: the last paragraph, when every line of it is a footer (or continues one).
    paragraphs, cur = [], []
    for ln in lines[1:]:
        if ln:
            cur.append(ln)
        elif cur:
            paragraphs.append(cur); cur = []
    if cur:
        paragraphs.append(cur)
    footers = []
    if paragraphs and FOOTER_RE.match(paragraphs[-1][0]):
        footers = [ln for ln in paragraphs[-1] if FOOTER_RE.match(ln)]
    body = "\n".join(lines[1:])

    # BREAKING CHANGE: uppercase (spec 15), and among the footers (spec 8).
    for mm in re.finditer(r"^(breaking[ -]change):", body, re.MULTILINE | re.IGNORECASE):
        if mm[1] not in ("BREAKING CHANGE", "BREAKING-CHANGE"):
            errors.append(f"CC-08 {mm[1]!r} must be uppercase: 'BREAKING CHANGE:'")
        elif not any(ln.startswith(mm[1]) for ln in footers):
            warns.append("CC-07 'BREAKING CHANGE:' is not in the last paragraph, after a blank line")
    # A trailer token with spaces ('Reviewed by: X', 'Signed off by: X'), in the last paragraph.
    # Limited to the '... by' trailers: a prose line such as 'Not included: x' is not a footer.
    if len(paragraphs) >= 1 and len(lines) > 2:
        for ln in paragraphs[-1]:
            mm = re.match(r"^([A-Z][a-z-]*(?: [a-z]+)* by): \S", ln)
            if mm:
                errors.append(f"CC-07 footer token {mm[1]!r} has spaces: use '{mm[1].replace(' ', '-')}'")
    if "(BREAKING CHANGE" in header.upper():
        errors.append("CC-08 the breaking-change explanation goes in a 'BREAKING CHANGE:' footer, not the header")

    if m and m["bang"] and not re.search(r"^BREAKING[ -]CHANGE: ", body, re.MULTILINE):
        warns.append("CC-08 '!' with no 'BREAKING CHANGE:' footer saying what breaks and how to migrate")

    for i, ln in enumerate(lines[2:], start=3):
        if len(ln) > 100 and not re.search(r"https?://", ln):
            warns.append(f"CC-06 line {i} is {len(ln)} characters (wrap the body at 72)")
    return errors, warns


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    src = ap.add_mutually_exclusive_group()
    src.add_argument("--message", "-m")
    src.add_argument("--file", "-F")
    ap.add_argument("--types", help="comma-separated type list (the repository's convention)")
    a = ap.parse_args()
    if a.message is not None:
        text = a.message
    elif a.file:
        with open(a.file, encoding="utf-8") as f:
            text = f.read()
    else:
        text = sys.stdin.read()
    types = [t.strip().lower() for t in a.types.split(",")] if a.types else TYPES
    errors, warns = check(text, types)
    print("header:", (text.splitlines() or [""])[0])
    for e in errors:
        print("  ERROR", e)
    for w in warns:
        print("  WARN ", w)
    print("check_message:", "FAIL" if errors else ("OK with warnings" if warns else "OK"))
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()

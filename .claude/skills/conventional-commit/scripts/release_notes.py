#!/usr/bin/env python3
"""Next SemVer version and release notes from the Conventional Commits since the last tag.

Usage (run from the repository):
  python3 -I release_notes.py --print-version            # 1.4.0
  python3 -I release_notes.py --notes > notes.md         # the section body, for gh release --notes-file
  python3 -I release_notes.py --write CHANGELOG.md       # prepend the section (Keep a Changelog)
  options: --from <tag>  --to <rev> (HEAD)  --version <x.y.z>  --date <YYYY-MM-DD>  --all  --tag-prefix v

Bump: a breaking change -> major (minor while the version is 0.x); feat -> minor; fix, perf, revert -> patch.
Nothing user-facing since the tag (only docs, chore, ci...) -> exit 3 and no output, unless --version is given.
Non-conventional commits are listed under "Other" and counted on stderr.
"""
import argparse
import datetime
import os
import re
import subprocess
import sys

HEADER_RE = re.compile(r"^(?P<type>[A-Za-z]+)(?:\((?P<scope>[^()]+)\))?(?P<bang>!)?: (?P<desc>.+)$")
BREAKING_RE = re.compile(r"^BREAKING[ -]CHANGE: (?P<text>.+(?:\n(?!\S+(?:: | #)).+)*)", re.MULTILINE)
SECTIONS = [  # (title, types) in the order they print; Keep a Changelog names where one fits
    ("Added", {"feat"}),
    ("Fixed", {"fix"}),
    ("Changed", {"perf", "refactor"}),
    ("Reverted", {"revert"}),
]
MAINTENANCE = {"docs", "style", "test", "build", "ci", "chore"}
INTRO = (
    "# Changelog\n\nAll notable changes to this project are documented in this file.\n\n"
    "The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),\n"
    "and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).\n"
)


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def last_tag(prefix, to):
    try:
        return git("describe", "--tags", "--abbrev=0", "--match", f"{prefix}[0-9]*", to).strip()
    except subprocess.CalledProcessError:
        return None


def repo_url():
    try:
        url = git("remote", "get-url", "origin").strip()
    except subprocess.CalledProcessError:
        return None
    m = re.match(r"^(?:git@|ssh://git@)([^:/]+)[:/](.+?)(?:\.git)?$", url) or re.match(r"^https?://([^/]+)/(.+?)(?:\.git)?$", url)
    return f"https://{m[1]}/{m[2]}" if m else None


def commits(rng):
    out = git("log", "--no-merges", "--format=%H%x1f%s%x1f%b%x1e", rng)
    for rec in out.split("\x1e"):
        rec = rec.strip("\n")
        if rec:
            sha, subject, body = (rec.split("\x1f") + ["", ""])[:3]
            yield sha, subject.strip(), body.strip()


def bump(version, level):
    major, minor, patch = (int(x) for x in version.split("."))
    if level == "major":
        return f"{major}.{minor + 1}.0" if major == 0 else f"{major + 1}.0.0"
    if level == "minor":
        return f"{major}.{minor + 1}.0"
    return f"{major}.{minor}.{patch + 1}"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--from", dest="since")
    ap.add_argument("--to", default="HEAD")
    ap.add_argument("--version")
    ap.add_argument("--date", default=datetime.date.today().isoformat())
    ap.add_argument("--tag-prefix", default="v")
    ap.add_argument("--all", action="store_true", help="also list docs/test/build/ci/chore/style under Maintenance")
    out = ap.add_mutually_exclusive_group(required=True)
    out.add_argument("--print-version", action="store_true")
    out.add_argument("--notes", action="store_true")
    out.add_argument("--write", metavar="FILE")
    a = ap.parse_args()

    since = a.since or last_tag(a.tag_prefix, a.to)
    rng = f"{since}..{a.to}" if since else a.to
    prev = since[len(a.tag_prefix):] if since and since.startswith(a.tag_prefix) else (since or "0.0.0")
    if not re.fullmatch(r"\d+\.\d+\.\d+", prev):
        sys.exit(f"release_notes: the last tag {since!r} is not {a.tag_prefix}X.Y.Z; pass --from and --version")

    groups = {title: [] for title, _ in SECTIONS}
    breaking, maintenance, other = [], [], []
    level = None
    for sha, subject, body in commits(rng):
        short = sha[:7]
        m = HEADER_RE.match(subject)
        if not m:
            other.append(f"- {subject} ({short})")
            continue
        t = m["type"].lower()
        scope = f"**{m['scope']}:** " if m["scope"] else ""
        line = f"- {scope}{m['desc']} ({short})"
        notes = [b["text"].replace("\n", " ") for b in BREAKING_RE.finditer(body)]
        if m["bang"] or notes:
            breaking.append(f"- {scope}{notes[0] if notes else m['desc']} ({short})")
            level = "major"
        for title, types in SECTIONS:
            if t in types:
                groups[title].append(line)
        if t in MAINTENANCE:
            maintenance.append(line)
        if t == "feat" and level != "major":
            level = "minor"
        elif t in ("fix", "perf", "revert") and level is None:
            level = "patch"

    if other:
        print(f"release_notes: {len(other)} commit(s) are not Conventional Commits; listed under Other", file=sys.stderr)
    if level is None and not a.version:
        print(f"release_notes: nothing user-facing in {rng} (no feat, fix, perf, revert or breaking change)", file=sys.stderr)
        sys.exit(3)
    version = a.version or bump(prev, level)
    if a.print_version:
        print(version)
        return

    parts = []
    if breaking:
        parts.append("### BREAKING CHANGES\n\n" + "\n".join(breaking))
    for title, _ in SECTIONS:
        if groups[title]:
            parts.append(f"### {title}\n\n" + "\n".join(groups[title]))
    if a.all and maintenance:
        parts.append("### Maintenance\n\n" + "\n".join(maintenance))
    if other:
        parts.append("### Other\n\n" + "\n".join(other))
    notes = "\n\n".join(parts) + "\n"
    if a.notes:
        sys.stdout.write(notes)
        return

    tag = f"{a.tag_prefix}{version}"
    url = repo_url()
    section = f"## [{version}] - {a.date}\n\n{notes}"
    link = f"[{version}]: {url}/compare/{since}...{tag}\n" if url and since else (f"[{version}]: {url}/releases/tag/{tag}\n" if url else "")
    text = open(a.write, encoding="utf-8").read() if os.path.exists(a.write) else INTRO
    if f"## [{version}]" in text:
        sys.exit(f"release_notes: {a.write} already has a section for {version}")
    m = re.search(r"^## \[Unreleased\].*?(?=^## \[|\Z)", text, re.MULTILINE | re.DOTALL) or re.search(r"^## \[", text, re.MULTILINE)
    if m and text[m.start():].startswith("## [Unreleased]"):
        pos = m.end()
    elif m:
        pos = m.start()
    else:
        pos = len(text.rstrip("\n")) + 1
        text = text.rstrip("\n") + "\n\n"
        pos = len(text)
    text = text[:pos] + section + "\n" + text[pos:]
    if link:
        refs = re.search(r"^\[[^\]]+\]: https?://", text, re.MULTILINE)
        text = text[: refs.start()] + link + text[refs.start():] if refs else text.rstrip("\n") + "\n\n" + link
    with open(a.write, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"release_notes: wrote {version} into {a.write} ({rng})")


if __name__ == "__main__":
    main()

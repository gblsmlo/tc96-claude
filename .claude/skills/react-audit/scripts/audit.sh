#!/usr/bin/env bash
# Performance audit by impact tier: runs the sibling probe sets once and groups hits by tier.
# Usage: bash audit.sh <target> [out-dir]   (out-dir default: .react-audit)
# A hit is a lead, not a finding: confirm by sampling (SKILL.md, step 3).
set -uo pipefail

TARGET="${1:-}"
if [ -z "$TARGET" ]; then [ -d src ] && TARGET=src || TARGET=.; fi
OUT="${2:-.react-audit}"
HERE="$(cd "$(dirname "$0")" && pwd)"
SKILLS="$HERE/../.."
mkdir -p "$OUT"
rm -f "$OUT"/bundle.txt "$OUT"/best-practices.txt "$OUT"/tanstack.txt

nearest_package_json() {
  local d inside; d="$(cd "$TARGET" && pwd)"
  inside="$(find "$TARGET" -maxdepth 2 -name package.json -not -path '*/node_modules/*' 2>/dev/null | head -1)"
  [ -n "$inside" ] && { echo "$inside"; return; }
  while [ "$d" != "/" ]; do
    [ -f "$d/package.json" ] && { echo "$d/package.json"; return; }
    d="$(dirname "$d")"
  done
}
PKG="$(nearest_package_json)"

run() {  # family, skill, extra-args...
  local family="$1" skill="$2"; shift 2
  local script="$SKILLS/$skill/scripts/probes.sh"
  if [ ! -f "$script" ]; then echo "   skipped: $skill not found"; return; fi
  bash "$script" "$TARGET" "$@" 2>/dev/null | sed $'s/\033\\[[0-9;]*m//g' > "$OUT/$family.txt"
}

count_files() { rg --files "$@" "$TARGET" 2>/dev/null | wc -l | tr -d ' '; }

printf '\n== Inventory  %s\n' "$TARGET"
SRC=$(count_files -g '*.{ts,tsx,js,jsx}' -g '!node_modules' -g '!dist' -g '!*.test.*' -g '!*.spec.*' -g '!*.stories.*')
TSX=$(count_files -g '*.{tsx,jsx}' -g '!node_modules' -g '!dist' -g '!*.test.*' -g '!*.spec.*' -g '!*.stories.*')
echo "   source files: $SRC · components (tsx/jsx): $TSX · package.json: ${PKG:-none}"

printf '\n== Probes\n'
run bundle react-bundle
run best-practices react-best-practices
TANSTACK=no
if [ -n "$PKG" ] && grep -q '@tanstack/' "$PKG"; then
  TANSTACK=yes
  run tanstack tanstack-review
else
  echo "   skipped: tanstack-review (no @tanstack/ in ${PKG:-any package.json})"
fi
for f in bundle best-practices tanstack; do [ -f "$OUT/$f.txt" ] && echo "   ran: $f -> $OUT/$f.txt"; done

dep() { [ -n "$PKG" ] && grep -qE "\"$1\"" "$PKG" && echo yes || echo no; }
REACT_VERSION="$( [ -n "$PKG" ] && grep -oE '"react"[[:space:]]*:[[:space:]]*"[^"]+"' "$PKG" | head -1 | sed -E 's/.*:[[:space:]]*"([^"]+)"/\1/' )"
COMPILER=no
if [ -n "$PKG" ] && grep -qE 'babel-plugin-react-compiler|react-compiler-runtime' "$PKG"; then COMPILER=yes
elif rg -q --no-messages 'babel-plugin-react-compiler|reactCompiler|react-compiler' -g 'vite.config.*' -g 'next.config.*' -g 'babel.config.*' -g '.babelrc*' "$(dirname "${PKG:-.}")" 2>/dev/null; then COMPILER=yes; fi
STRICT=no; rg -q --no-messages 'StrictMode|reactStrictMode' "$TARGET" "$(dirname "${PKG:-.}")" -g '!node_modules' 2>/dev/null && STRICT=yes
SSR=no
if [ "$(dep next)" = yes ] || [ "$(dep @tanstack/react-start)" = yes ] || [ "$(dep @remix-run/react)" = yes ] || [ "$(dep react-router)" = yes ] || [ "$(dep waku)" = yes ] \
   || rg -q --no-messages "createServerFn|['\"]use server['\"]|renderToString|renderToPipeableStream|getServerSideProps" "$TARGET" -g '!node_modules' 2>/dev/null; then SSR=yes; fi

printf '\n== Environment (tier 0)\n'
echo "   React version: ${REACT_VERSION:-unknown}"
echo "   React Compiler: $COMPILER$([ "$COMPILER" = yes ] && echo ' (REACT-PERF-02 rows dropped)')"
echo "   StrictMode: $STRICT"
echo "   SSR / server code hint: $SSR"
echo "   Zustand: $(dep zustand)"
echo "   TanStack: $TANSTACK (Query: $(dep @tanstack/react-query), Router: $(dep @tanstack/react-router))"

OUT="$OUT" COMPILER="$COMPILER" SSR="$SSR" python3 - <<'PY'
import os, re, pathlib

out = pathlib.Path(os.environ["OUT"])
compiler = os.environ["COMPILER"] == "yes"
ssr = os.environ["SSR"] == "yes"

def ids(prefix, *spans):
    r = []
    for s in spans:
        a, b = s if isinstance(s, tuple) else (s, s)
        r += [f"{prefix}-{n:02d}" for n in range(a, b + 1)]
    return r

TIERS = [
    (1, "Waterfalls", "CRITICAL",
     ids("REACT-BUNDLE", (1, 3)) + ids("REACT-BP", (7, 9)) + ids("REACT-ASYNC", 1, 6, 8) + ["REACT-EFFECT-06"]),
    (2, "Bundle size", "CRITICAL",
     ids("REACT-BUNDLE", (4, 9)) + ids("REACT-ASYNC", 4, 5) + ["REACT-DOM-07"]),
    (3, "Server", "HIGH", ids("REACT-BP", (10, 13)) + ["TSQ-SSR-04"]),
    (4, "Client data fetching", "MEDIUM-HIGH",
     ids("REACT-BP", (14, 18)) + ["REACT-PAT-03", "REACT-UTIL-03", "REACT-UTIL-04"]),
    (5, "Re-renders", "MEDIUM",
     ids("REACT-BP", (1, 5), (19, 21), 34) + ids("REACT-PAT", 1, 2, 4) + ids("REACT-STATE", 1, 4, 7, 8) + ids("REACT-PERF", (1, 6), 10)),
    (6, "Rendering", "MEDIUM",
     ids("REACT-BP", (22, 25)) + ids("REACT-PERF", 7, 9) + ids("REACT-ASYNC", 2, 10)),
    (7, "JS micro-optimization", "LOW-MEDIUM", ids("REACT-BP", (26, 33))),
]
TIER_OF = {}
for n, _, _, members in TIERS:
    for i in members:
        TIER_OF.setdefault(i, n)

ID = r"((?:REACT|TSQ)-[A-Z0-9]+-\d+)"
LINE = re.compile(rf"^(\S+?):(\d+)\s+{ID}\s+(.*)$")
TSQ_HEAD = re.compile(rf"^== \w+ \[{ID}\]")
TSQ_HIT = re.compile(r"^\s+(\S+?):(\d+):")

hits = {}  # id -> {file: count}
def add(i, f):
    hits.setdefault(i, {}).setdefault(f, 0)
    hits[i][f] += 1

for fam in ("bundle", "best-practices"):
    f = out / f"{fam}.txt"
    if f.exists():
        for line in f.read_text(errors="replace").splitlines():
            m = LINE.match(line)
            if m:
                add(m.group(3), m.group(1))
tsq_ids = set()
f = out / "tanstack.txt"
if f.exists():
    cur = None
    for line in f.read_text(errors="replace").splitlines():
        m = TSQ_HEAD.match(line)
        if m:
            cur = m.group(1); continue
        m = TSQ_HIT.match(line)
        if cur and m:
            add(cur, m.group(1)); tsq_ids.add(cur)

if compiler:
    hits.pop("REACT-PERF-02", None)

def row(i):
    files = hits[i]
    top = max(files.items(), key=lambda kv: kv[1])
    return f"   {i}  {sum(files.values())} hit lines, {len(files)} files, top `{top[0]}` ({top[1]})"

print("\n== Hits by tier (lead, not finding; confirm by sampling)")
mapped_files = {}
for n, name, sev, _ in TIERS:
    print(f"\n-- Tier {n} {name} [{sev}]")
    if n == 3 and not ssr:
        print("   skipped: no server code detected in scope")
        continue
    found = sorted(i for i in hits if TIER_OF.get(i) == n)
    for i in found:
        print(row(i))
        for fl in hits[i]:
            mapped_files.setdefault(fl, set()).add(i)
    if n == 4:
        for i in sorted(tsq_ids):
            if i in TIER_OF:
                continue
            print(row(i) + "   (bridge: tanstack-review)")
            for fl in hits[i]:
                mapped_files.setdefault(fl, set()).add(i)
    if not found and not (n == 4 and tsq_ids):
        print("   no hit")

other = sorted(i for i in hits if i not in TIER_OF and i not in tsq_ids)
if other:
    print("\n-- Outside the tiers (not an audit finding here; hand to react-review / the owning skill)")
    for i in other:
        print(row(i))

print("\n== Hotspots: files hit by the most distinct IDs")
if not mapped_files:
    print("   none")
for fl, s in sorted(mapped_files.items(), key=lambda kv: (-len(kv[1]), kv[0]))[:10]:
    print(f"   {fl}  {len(s)} IDs: {', '.join(sorted(s))}")
print(f"\nRaw output per family: {out}/<family>.txt")
PY
exit 0

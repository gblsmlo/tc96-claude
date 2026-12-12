#!/usr/bin/env bash
# Checks the Plan's own output, by reading git and the run folder.
# Usage: bash exit-check.sh <board_id>  (from the target repository's root)
# One `ok:` or `missing:` line per check. Exit 0 when all hold, 1 otherwise.
# The test plan file is the `test-cases/...md` path named in plan.md's `## Context`; when that names
# a folder, the one test-cases file the test-plan commit added under it.
# plan.md's `## Tasks` tables need the columns `Task`, `Rows`, `Agent` and `Write paths`.
set -u

ID="${1:?usage: exit-check.sh <board_id>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

HERE="$(cd "$(dirname "$0")" && pwd -P)"
DIR=".specs/$ID"
PLAN="$DIR/plan.md"
RUN="$DIR/run.md"
SCORE="$DIR/scorecard.md"
WT=".claude/worktrees/$ID"
fail=0

check() {
  if [ "$1" = 0 ]; then echo "ok: $2"; else echo "missing: $2"; fail=1; fi
}

section() {
  awk -v h="## $2" '
    $0 ~ /^```/ { fence = !fence }
    !fence && $0 ~ /^## / { on = ($0 ~ "^" h "[ \t]*$"); next }
    on
  ' "$1"
}

has_section() { [ -f "$1" ] && grep -Eq "^## $2[[:space:]]*$" "$1"; }

[ -f "$PLAN" ] || { echo "missing: $PLAN exists"; exit 1; }

git show-ref --verify --quiet "refs/heads/$ID"; check $? "branch $ID exists"

TP_COMMIT=""
if git show-ref --verify --quiet "refs/heads/$ID"; then
  TP_COMMIT="$(git log "$ID" --format='%H %s' | awk '$2 ~ /^test(\(|:)/ && /add the test plan/ { print $1; exit }')"
fi
[ -n "$TP_COMMIT" ]; check $? "branch $ID has the test plan commit (test(...): add the test plan ...)"

TP_FILE=""
if has_section "$PLAN" Context; then
  NAMED="$(section "$PLAN" Context | grep -Eo 'test-cases/[A-Za-z0-9_./-]*' | head -n1 | sed 's/[.]$//' || true)"
  if [ -n "$NAMED" ]; then
    case "$NAMED" in
      *.md) TP_FILE="$NAMED" ;;
      *)
        if [ -n "$TP_COMMIT" ]; then
          ADDED="$(git show --name-only --format= "$TP_COMMIT" | grep -E "^${NAMED%/}/.*[.]md$" || true)"
          [ "$(printf '%s' "$ADDED" | grep -c .)" = 1 ] && TP_FILE="$ADDED"
        fi
        ;;
    esac
  fi
fi
[ -n "$TP_FILE" ]; check $? "plan.md ## Context names one test plan file under test-cases/"

if [ -n "$TP_FILE" ] && git cat-file -e "$ID:$TP_FILE" 2>/dev/null; then
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  git show "$ID:$TP_FILE" > "$TMP/test-plan.md"
  OUT="$(bash "$HERE/coverage.sh" "$PLAN" "$TMP/test-plan.md" 2>&1)" && rc=0 || rc=$?
  check "$rc" "coverage.sh exits 0 for plan.md and $TP_FILE"
  [ "$rc" = 0 ] || printf '%s\n' "$OUT" | sed 's/^/  /'
else
  check 1 "coverage.sh exits 0 for plan.md and the test plan file (file not on branch $ID)"
fi

for s in Design Tasks; do
  has_section "$PLAN" "$s"; check $? "plan.md has ## $s"
done

[ -d "$DIR/design" ] && [ -n "$(find "$DIR/design" -type f -name '*.md' | head -n1)" ]; check $? "design/ has at least one file"

ROWS="$(awk -F'|' '
  function clean(s) { gsub(/[`*]/, "", s); gsub(/^[ \t]+|[ \t]+$/, "", s); sub(/^#/, "", s); return s }
  /^## / { on = ($0 ~ /^## Contract[ \t]*$/); t = 0; next }
  !on { next }
  $0 !~ /^\|/ { t = 0; next }
  !t { t = 1; h = $2; gsub(/[ \t`*]/, "", h); c = (h == "#"); next }
  c { f = clean($2); if (f != "" && f !~ /^-+$/) print f }
' "$PLAN")"

if has_section "$PLAN" Tasks && [ -n "$ROWS" ]; then
  TASKS="$(section "$PLAN" Tasks)"
  nomatch=""
  while IFS= read -r row; do
    esc="$(printf '%s' "$row" | sed 's/[][\.*^$+?(){}|/]/\\&/g')"
    printf '%s\n' "$TASKS" | grep -Eq "(^|[^A-Za-z0-9_-])${esc}($|[^A-Za-z0-9_-])" || nomatch="$nomatch $row"
  done <<< "$ROWS"
  [ -z "$nomatch" ]; check $? "every contract row id appears in ## Tasks${nomatch:+ (no task for:$nomatch)}"
else
  check 1 "every contract row id appears in ## Tasks"
fi

if has_section "$PLAN" Tasks; then
  CLASH="$(section "$PLAN" Tasks | awk -F'|' '
    function clean(s) { gsub(/[`*]/, "", s); gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    /^\|/ {
      if (!t) {
        t = 1; ti = ag = wp = 0
        for (i = 2; i < NF; i++) {
          h = tolower(clean($i))
          if (h == "task" || h == "id") ti = i
          if (h == "agent") ag = i
          if (h ~ /^write paths?$/ || h == "writes") wp = i
        }
        next
      }
      if (!(ti && ag && wp)) next
      id = clean($ti); if (id ~ /^-+$/ || id == "") next
      agent = clean($ag)
      m = split($wp, ps, /<br *\/?>|[,;[:space:]]+/)
      for (k = 1; k <= m; k++) {
        p = clean(ps[k]); sub(/\/+$/, "", p)
        if (p == "" || p == "—" || p == "-") continue
        n++; tid[n] = id; tag[n] = agent; tp[n] = p
      }
      next
    }
    { t = 0 }
    END {
      for (a = 1; a <= n; a++) for (b = a + 1; b <= n; b++) {
        if (tid[a] == tid[b] || tag[a] == tag[b]) continue
        if (tp[a] == tp[b] || index(tp[a] "/", tp[b] "/") == 1 || index(tp[b] "/", tp[a] "/") == 1)
          print tid[a] "(" tag[a] ") and " tid[b] "(" tag[b] ") both write " tp[a] " / " tp[b]
      }
      if (!n) print "no write paths found in ## Tasks"
    }
  ')"
  [ -z "$CLASH" ]; check $? "no write path is listed for two tasks of different agents"
  [ -z "$CLASH" ] || printf '%s\n' "$CLASH" | sed 's/^/  /'
else
  check 1 "no write path is listed for two tasks of different agents (no ## Tasks)"
fi

[ -f "$RUN" ] && section "$RUN" Tasks | grep -Eq '^\|'; check $? "run.md has a ## Tasks table"

if has_section "$SCORE" Plan; then
  section "$SCORE" Plan | grep -Eq 'Result:'; check $? "scorecard.md has ## Plan with a Result line"
else
  check 1 "scorecard.md has ## Plan with a Result line"
fi

exit "$fail"

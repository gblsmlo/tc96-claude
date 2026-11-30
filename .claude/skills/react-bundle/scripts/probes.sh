#!/usr/bin/env bash
# react-bundle probes. Usage: bash probes.sh [target]   (default: src, or . when src does not exist)
# Each hit prints file:line and the ID to cite. A probe points; it is not a finding: read the passage first.
set -uo pipefail

TARGET="${1:-}"
if [ -z "$TARGET" ]; then [ -d src ] && TARGET=src || TARGET=.; fi

HEAVY='analytics|segment|mixpanel|amplitude|posthog|hotjar|intercom|crisp|sentry|datadog|logrocket|monaco-editor|@monaco-editor|codemirror|chart\.js|recharts|echarts|highcharts|d3|apexcharts|three|mapbox-gl|leaflet|pdfjs-dist|xlsx|moment|lodash'

hits=0
mapfile -t FILES < <(find "$TARGET" -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' \) \
  -not -path '*/node_modules/*' -not -path '*/dist/*' -not -path '*/build/*' -not -name '*.test.*' -not -name '*.spec.*' | sort)

report() { echo "$1:$2  $3  $4"; hits=$((hits + 1)); }

[ "${#FILES[@]}" -eq 0 ] && { echo "no hits (no source files under $TARGET)"; exit 0; }

page_like() { [[ "$1" =~ (^|/)(pages?|routes?)/ || "$1" =~ (page|route)\.[jt]sx?$ ]]; }

for f in "${FILES[@]}"; do
  if page_like "$f"; then
    first="$(awk '
      /^[[:space:]]*return[[:space:]]*[(<]/ { exit }
      /(^|[^[:alnum:]_])await[[:space:]]/ { n++; if (!line) line = FNR }
      END { if (n >= 2) print line }' "$f")"
    [ -n "$first" ] && report "$f" "$first" REACT-BUNDLE-01 "two or more awaits before the first return of a page"
    first="$(grep -nE 'await[[:space:]]+Promise\.(all|allSettled)' "$f" | head -1 | cut -d: -f1)"
    [ -n "$first" ] && [ -z "$(awk -v l="$first" 'FNR < l && /^[[:space:]]*return[[:space:]]*[(<]/ { print 1; exit }' "$f")" ] \
      && report "$f" "$first" REACT-BUNDLE-01 "await Promise.all at the root of a page"
  fi

  while IFS=: read -r line _; do
    report "$f" "$line" REACT-ASYNC-04 "lazy( inside a component body (indented)"
  done < <(grep -nE '^[[:space:]]+.*[^[:alnum:]_.]lazy\(' "$f")

  if grep -qE '[^[:alnum:]_.]lazy\(' "$f" && ! grep -qE 'Suspense' "$f"; then
    line="$(grep -nE '[^[:alnum:]_.]lazy\(' "$f" | head -1 | cut -d: -f1)"
    report "$f" "$line" REACT-ASYNC-05 "lazy with no Suspense in the same file (heuristic: the ancestor may live elsewhere)"
  fi

  while IFS=: read -r line _; do
    report "$f" "$line" REACT-BUNDLE-07 'import() with a template-literal path'
  done < <(grep -nE 'import\(`' "$f")

  while IFS=: read -r line _; do
    report "$f" "$line" REACT-BUNDLE-09 "static import of a known heavy or third-party SDK (see REACT-BUNDLE-05, -06)"
  done < <(grep -nE "^[[:space:]]*import[^'\"]*from[[:space:]]+['\"]($HEAVY)(/[^'\"]*)?['\"]" "$f")
done

[ "$hits" -eq 0 ] && echo "no hits"
exit 0

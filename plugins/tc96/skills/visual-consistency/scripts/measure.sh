#!/usr/bin/env bash
# Measures of alignment and repeated values, for the skill visual-consistency. Only reads the page.
#
#   measure.sh items <page> '<css selector>'    compares the elements that match: heights, the edges
#                                               of their parts, their styles.
#   measure.sh values <page> ['<css selector>'] every spacing, font size, radius and shadow in use
#                                               inside the element (body when none), with its count.
#
# Needs the browser started with browser.sh of the skill browser-inspector; <page> is its number.
# Exit codes: 0 done, 1 no browser is running or it failed, 2 wrong arguments.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BROWSER="$HERE/../../browser-inspector/scripts/browser.sh"

usage() { sed -n '4,7s/^# *//p' "$0" >&2; exit 2; }

command="${1:-}"; page="${2:-}"; selector="${3:-}"
case "$command" in
  items) [ -n "$selector" ] || usage ;;
  values) selector="${selector:-body}" ;;
  *) usage ;;
esac
[[ "$page" =~ ^[0-9]+$ ]] || usage

# The value of the script comes back as a JSON string inside a fenced block.
value() {
  python3 -I -c '
import json, re, sys
text = sys.stdin.read()
found = re.search(r"\x60{3}json\n(\".*\")\n\x60{3}", text, re.S)
print(json.loads(found.group(1)) if found else text.strip())
'
}

quoted="$(node -p 'JSON.stringify(process.argv[1])' -- "$selector")" || exit 1
bash "$BROWSER" evaluate_script "() => { $(cat "$HERE/probe.js")
return probe.$command($quoted) }" --pageId "$page" | value

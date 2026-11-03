#!/usr/bin/env bash
# Unit tests for .claude/hooks/biome-format.sh, fed with synthetic PostToolUse payloads.
# No model calls, no cost. Usage: bash evals/harness/test_biome_hook.sh
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
H="$PROJECT/.claude/hooks/biome-format.sh"
W=$(new_workdir biome-hook); T="$W/fixture"
bash "$EVALS/fixture/setup.sh" "$T" >/dev/null || exit 1
cd "$T" || exit 1
export TMPDIR="$W/state"; mkdir -p "$TMPDIR"; unset BIOME_HOOK_LOG

pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }
payload() { jq -n --arg t "$1" --arg f "$2" '{tool_name:$t, tool_input:{file_path:$f}}'; }
changed() { git status --short -- src | awk '{print $2}' | tr '\n' ' '; }
B=$T/src/shared/ui/Badge.tsx; C=$T/src/features/contact/components/ContactForm.tsx; L=$T/src/features/invoices/components/InvoiceList.tsx

printf 'export function Badge({ label }: { label: string }) {\n      return <span className="rounded-md bg-muted px-2 py-0.5 text-sm">{label}</span>;\n}\n' > "$B"
out=$(payload Edit "$B" | "$H"); check "T1 no biome config -> file left as written, no output" '[ -z "$out" ] && grep -q ";$" "$B"'

cat > biome.json <<'J'
{ "formatter": { "indentStyle": "space", "indentWidth": 2, "lineWidth": 100 },
  "javascript": { "formatter": { "quoteStyle": "single", "semicolons": "asNeeded" } } }
J
out=$(payload Write "$B" | "$H")
check "T2 edited file formatted to repo style (= HEAD), nothing else touched" '[ -z "$out" ] && git diff --quiet -- src'

out=$(payload Edit "$L" | "$H")
check "T3 leftover diagnostic -> decision block naming the rule" 'echo "$out" | jq -e ".decision==\"block\" and (.reason|test(\"useJsxKeyInIterable\"))" >/dev/null'
check "T3b only the edited file may change" '[ "$(changed)" = "" ] || [ "$(changed)" = "src/features/invoices/components/InvoiceList.tsx " ]'

out=$(payload Edit "$L" | "$H"); check "T4 same content again -> silent (dedupe)" '[ -z "$out" ]'

r1="$W/r1"; r2="$W/r2"; printf '\n' >> "$L"
payload Edit "$L" | "$H" > "$r1" & payload Edit "$L" | "$H" > "$r2" & wait
check "T5 two parallel registrations -> exactly one report" '[ "$(cat "$r1" "$r2" | grep -c decision)" = 1 ]'

echo "# x" > README.md; out=$(payload Write "$T/README.md" | "$H"); check "T6 unsupported file -> skip" '[ -z "$out" ]'
out=$(payload Edit "$T/node_modules/zod/package.json" | "$H"); check "T7 node_modules -> skip" '[ -z "$out" ]'

out=$(jq -n --arg f "$C" '{tool_name:"MultiEdit", tool_input:{file_path:$f, edits:[]}}' | "$H")
check "T8 MultiEdit payload handled" 'echo "$out" | jq -e ".reason|test(\"useUniqueElementIds\")" >/dev/null'

out=$(echo '{"tool_name":"Edit","tool_input":{}}' | "$H"); check "T9 malformed payload -> silent" '[ -z "$out" ]'

mv node_modules/.bin/biome node_modules/.bin/biome.off; printf 'x;\n' > "$T/src/tmp.ts"
out=$(payload Edit "$T/src/tmp.ts" | "$H"); check "T10 no local biome -> skip, file untouched" '[ -z "$out" ] && [ "$(cat "$T/src/tmp.ts")" = "x;" ]'
mv node_modules/.bin/biome.off node_modules/.bin/biome

mkdir -p packages/web/src && echo '{ "root": false, "javascript": { "formatter": { "quoteStyle": "double" } } }' > packages/web/biome.json
printf "export const a = 'x'\n" > packages/web/src/a.ts; out=$(payload Write "$T/packages/web/src/a.ts" | "$H")
check "T11 nearest config wins (monorepo package)" 'grep -q "\"x\"" packages/web/src/a.ts'

echo "--- $pass passed, $fail failed   (work dir: $W)"
[ "$fail" -eq 0 ]

#!/usr/bin/env bash
# Tests for .claude/skills/fsd-review/scripts/fsd_probes.py against evals/fixture-fsd/.
# No model calls, no cost. Usage: bash evals/harness/test_fsd_probes.sh
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
P="$PROJECT/.claude/skills/fsd-review/scripts/fsd_probes.py"
FX="$EVALS/fixture-fsd"; W=$(new_workdir fsd-probes)
cp -r "$FX/base" "$W/fx"
probe() { python3 -I "$P" "$@" | awk -F'\t' 'NF==4 {print $1"\t"$2"\t"$3}'; }
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }

cd "$W/fx" || exit 1
probe --usage > "$W/actual.tsv"
check "P1 full audit output equals expected.tsv ($(wc -l < "$FX/expected.tsv") findings)" 'diff -u "$FX/expected.tsv" "$W/actual.tsv" > "$W/p1.diff"'
[ -s "$W/p1.diff" ] && cat "$W/p1.diff"

out=$(probe src/pages/cart/ui/CartPage.tsx)
check "P2 review scope: only the changed file is reported" '[ "$out" = "$(printf "FSD-IMP-02\tblocker\tsrc/pages/cart/ui/CartPage.tsx:1")" ]'

out=$(probe src/features/checkout/ui/Checkout.tsx)
check "P3 fsd-allow marker downgrades to info" '[ "$out" = "$(printf "FSD-IMP-02\tinfo\tsrc/features/checkout/ui/Checkout.tsx:2")" ]'

sed -i 's|// fsd-allow FSD-IMP-02: .*|// fsd-allow FSD-IMP-02:|' src/features/checkout/ui/Checkout.tsx
out=$(probe src/features/checkout/ui/Checkout.tsx)
check "P4 fsd-allow without a reason does not count" '[ "$out" = "$(printf "FSD-IMP-02\tblocker\tsrc/features/checkout/ui/Checkout.tsx:2")" ]'

out=$(probe --usage | grep -c PLACE-02 || true); out2=$(probe | grep -c PLACE-02 || true)
check "P5 consumer counts only with --usage" '[ "$out" -gt 0 ] && [ "$out2" -eq 0 ]'

mkdir -p "$W/empty/src/app" "$W/empty/src/pages/home" "$W/empty/src/shared/ui" "$W/empty/src/features"
echo 'export const a = 1' > "$W/empty/src/app/a.ts"; echo 'export {}' > "$W/empty/src/pages/home/index.ts"; echo 'export {}' > "$W/empty/src/shared/ui/index.ts"
out=$(cd "$W/empty" && probe)
check "P6 empty layer folder -> FSD-LAYER-01, nothing else" '[ "$out" = "$(printf "FSD-LAYER-01\tminor\tsrc/features")" ]'

mkdir -p "$W/notfsd/src/components"; echo 'export {}' > "$W/notfsd/src/components/a.ts"
out=$(cd "$W/notfsd" && python3 -I "$P" 2>&1); code=$?
check "P7 non-FSD project -> clear error, non-zero exit" '[ $code -ne 0 ] && echo "$out" | grep -q "no FSD root"'

# features/ + shared/ is Feature-Based Architecture (the frontend-* fixture): must not be read as FSD
cp -r "$EVALS/fixture/base" "$W/fba"
out=$(cd "$W/fba" && python3 -I "$P" 2>&1); code=$?
check "P8 Feature-Based layout (features/ + shared/) is not FSD" '[ $code -ne 0 ] && echo "$out" | grep -q "Feature-Based Architecture"'

echo "--- $pass passed, $fail failed   (work dir: $W)"
[ "$fail" -eq 0 ]

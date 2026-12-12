#!/usr/bin/env bash
# Exit check of delivery-4-verify. Prints one ok:/missing: line per check; exit 0 when all hold.
# Usage: bash exit-check.sh <board_id>           (from the target repository's root)
set -uo pipefail

ID="${1:?usage: exit-check.sh <board_id>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

RUN=".specs/$ID"
fail=0
ok() { echo "ok: $1"; }
missing() { echo "missing: $1"; fail=1; }

section() { # <file> <heading>
  awk -v h="## $2" '$0 == h { on = 1; next } /^## / { on = 0 } on' "$1" 2>/dev/null
}

if git show-ref --verify --quiet "refs/heads/$ID" && git show-ref --verify --quiet "refs/heads/$ID-qa" \
   && git merge-base --is-ancestor "refs/heads/$ID-qa" "refs/heads/$ID"; then
  ok "$ID-qa is merged into $ID"
else
  missing "$ID-qa merged into $ID"
fi

if [ -s "$RUN/proofs.md" ]; then ok "proofs.md exists and is not empty"; else missing "proofs.md with content"; fi

if [ -f "$RUN/verification.md" ] && section "$RUN/verification.md" Verifier | grep -q '^Verdict: pass'; then
  ok "verification.md ## Verifier: Verdict: pass"
else
  missing "verification.md ## Verifier with a Verdict: pass line"
fi

if [ -f "$RUN/scorecard.md" ] && grep -qx '## Verify' "$RUN/scorecard.md"; then ok "scorecard.md has ## Verify"
else missing "scorecard.md ## Verify"; fi

exit $fail

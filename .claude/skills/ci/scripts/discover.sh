#!/usr/bin/env bash
# Read-only discovery of a repository's GitHub Actions CI, for the `ci` skill. Run from the repository root.
set -uo pipefail

section() { printf '\n## %s\n' "$1"; }

if [ ! -d .github/workflows ]; then
  echo "no .github/workflows in $(pwd): run from the repository root"
  exit 1
fi

section "Workflows (triggers, concurrency, permissions, services, secrets)"
for f in .github/workflows/*.y*ml; do
  printf '\n### %s\n' "$f"
  awk '/^on:/{p=1} p&&/^[a-z]/&&!/^on:/{p=0} p' "$f" | sed 's/^/  /'
  grep -nE '^\s*(concurrency|cancel-in-progress|permissions|services):' "$f" | sed 's/^/  /'
  grep -noE 'secrets\.[A-Za-z0-9_]+' "$f" | sort -u -t: -k2 | sed 's/^/  /'
  grep -nE '^\s*paths(-ignore)?:' "$f" | sed 's/^/  paths filter → /'
done

section "uses: not pinned by a full SHA (CI-20)"
grep -rnE '^\s*-?\s*uses:\s*[^ ]+@' .github | grep -vE '@[0-9a-f]{40}' | grep -vE 'uses:\s*\./' || echo "none"

section "checkout without persist-credentials: false (CI-22)"
grep -rlE 'uses:\s*actions/checkout@' .github 2>/dev/null | while IFS= read -r f; do
  grep -q 'persist-credentials: false' "$f" || echo "$f"
done

section "Event values interpolated inside run: (CI-23)"
grep -rnE 'run:.*\$\{\{\s*github\.event\.' .github || echo "none on one-line run:; check multi-line run: blocks by eye"

section "Root scripts (test, lint, typecheck, check, ci:*)"
if [ -f package.json ]; then
  grep -nE '"(test|lint|typecheck|check|format|fmt|build)[^"]*"\s*:|"ci:[^"]*"\s*:' package.json
  grep -nE '"packageManager"' package.json || true
  if grep -qE '\-\-sequential' package.json && ! grep -qE 'no-exit-on-error' package.json; then
    echo "note: --sequential without --no-exit-on-error: the first failing workspace hides the rest (CI-03)"
  fi
fi

section "Test env files (CI-04)"
git ls-files | grep -E '(^|/)\.env\.(test|example)$' || echo "none committed"

section "Existing CI config (plan rules, agent review, fake events)"
ls .github/ci .github/actions .github/agent-review 2>/dev/null || echo "none"

section "Tools"
for t in actionlint zizmor act gh docker jq; do
  if command -v "$t" >/dev/null 2>&1; then printf '%-10s %s\n' "$t" "$("$t" --version 2>&1 | head -1)"; else printf '%-10s missing\n' "$t"; fi
done

section "Free disk (act needs several GB, CI-39)"
df -h . | tail -1

section "Last runs of the default branch (CI-01)"
if command -v gh >/dev/null 2>&1; then
  branch=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')
  gh run list --branch "${branch:-main}" --limit 20 --json name,conclusion,createdAt,headSha \
    --jq '.[] | "\(.createdAt[:16]) \(.name) \(.conclusion // "running") \(.headSha[:9])"' 2>&1 | head -20
else
  echo "gh missing"
fi

section "Required checks (CI-18)"
if command -v gh >/dev/null 2>&1; then
  repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null)
  branch=${branch:-main}
  if ! checks=$(gh api "repos/$repo/branches/$branch/protection/required_status_checks" --jq '.contexts' 2>&1); then
    case "$checks" in
      *"HTTP 403"*) echo "unavailable (HTTP 403): a private repository on a free plan has no branch protection" ;;
      *"HTTP 404"*) echo "none: $branch has no required status checks" ;;
      *) echo "$checks" | head -3 ;;
    esac
  else
    echo "$checks"
  fi
fi

exit 0

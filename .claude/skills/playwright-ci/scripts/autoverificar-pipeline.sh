#!/usr/bin/env bash
# Self-check of a Playwright CI pipeline: the GitHub workflows and every playwright.config.*.
# Usage: bash autoverificar-pipeline.sh [workflows-dir] [config...]
#   workflows-dir defaults to .github/workflows; configs default to every
#   playwright*.config.* and *.config.ts that imports @playwright/test, outside node_modules.
# Grep-level: a ✓ means the pattern is there, not that the pipeline is right. Read each ✗.
set -uo pipefail

WF="${1:-.github/workflows}"
shift || true
if [ "$#" -gt 0 ]; then
  CONFIGS=("$@")
else
  mapfile -t CONFIGS < <(rg -l --no-messages -g '*.config.{ts,js,mjs,mts}' -g '!**/node_modules/**' \
    "from ['\"]@playwright/test['\"]" . 2>/dev/null | sort)
fi

if [ ! -d "$WF" ]; then
  echo "No workflows directory at $WF" >&2
  exit 2
fi

wf_has() { rg -n --no-messages -g '*.{yml,yaml}' -e "$1" "$WF"; }
cfg_has() { rg -q --no-messages -e "$2" "$1"; }

n=0
ok()   { n=$((n+1)); printf '%2d. ✓ %s\n' "$n" "$1"; }
na()   { n=$((n+1)); printf '%2d. – %s  (n/a: %s)\n' "$n" "$1" "$2"; }
fail() { n=$((n+1)); printf '\033[1m%2d. ✗ %s\033[0m  (%s)\n' "$n" "$1" "$2"
         [ -n "${3:-}" ] && echo "$3" | sed 's|^|      |'; }

SHARDED="$(wf_has '--shard[= ]')"
MERGE="$(wf_has 'merge-reports')"
RUNS_PW="$(wf_has 'playwright test|test:e2e|test:pr')"

# The configs a sharded run loads: the default playwright.config.*, or one a
# --shard line names. A second config for an unsharded suite (docs, a browser
# build) is held to the other checks only.
SHARD_CONFIGS=()
for c in "${CONFIGS[@]}"; do
  b="$(basename "$c")"
  if [[ "$b" =~ ^playwright\.config\. ]] || { [ -n "$SHARDED" ] && echo "$SHARDED" | rg -qF "$b"; }; then
    SHARD_CONFIGS+=("$c")
  fi
done

# Each config of the list without the pattern, one per line; empty when all have it.
configs_missing() {
  local pattern="$1" c
  shift
  for c in "$@"; do cfg_has "$c" "$pattern" || echo "$c"; done
}

echo "Playwright CI self-check — workflows: $WF · configs: ${CONFIGS[*]:-none}"

# 1–4: the shard and its report
if [ -z "$SHARDED" ]; then
  na "fullyParallel on, so --shard splits by test" "no --shard in the workflows"
  na "fail-fast: false on the shard matrix" "no --shard"
  na "blob reporter in CI and a merge-reports job" "no --shard"
  na "globalTimeout set, below the shard job's timeout" "no --shard"
else
  m="$(configs_missing 'fullyParallel:\s*true' "${SHARD_CONFIGS[@]}")"
  [ -z "$m" ] && ok "fullyParallel on, so --shard splits by test" \
    || fail "fullyParallel on, so --shard splits by test" PW-RUN-01 "$m"
  [ -n "$(wf_has 'fail-fast:\s*false')" ] && ok "fail-fast: false on the shard matrix" \
    || fail "fail-fast: false on the shard matrix" PW-CI-04 "$SHARDED"
  m="$(configs_missing "['\"]blob['\"]" "${SHARD_CONFIGS[@]}")"
  if [ -n "$MERGE" ] && [ -z "$m" ]; then ok "blob reporter in CI and a merge-reports job"
  else fail "blob reporter in CI and a merge-reports job" PW-RUN-06 "${m:-no merge-reports step in $WF}"; fi
  m="$(configs_missing 'globalTimeout' "${SHARD_CONFIGS[@]}")"
  [ -z "$m" ] && ok "globalTimeout set, below the shard job's timeout (compare by hand)" \
    || fail "globalTimeout set, below the shard job's timeout" PW-CI-06 "$m"
fi

# 5–7: the merge and what the run page shows
if [ -z "$MERGE" ]; then
  na "merge job runs when a shard failed (!cancelled())" "no merge-reports"
  na "merge writes json beside html, for the job summary" "no merge-reports"
else
  [ -n "$(wf_has '!\s*cancelled\(\)')" ] && ok "merge job runs when a shard failed (!cancelled())" \
    || fail "merge job runs when a shard failed (!cancelled())" PW-CI-04 "$MERGE"
  echo "$MERGE" | rg -q 'json' && ok "merge writes json beside html, for the job summary" \
    || fail "merge writes json beside html, for the job summary" PW-CI-05 "$MERGE"
fi
if [ -n "$SHARDED" ] && [ -n "$(wf_has 'install.*(webkit|firefox)|engine')" ]; then
  [ -n "$(wf_has 'PLAYWRIGHT_BLOB_OUTPUT_NAME')" ] && ok "blob name carries the engine when engines share shard numbers" \
    || fail "blob name carries the engine when engines share shard numbers" PW-CI-04 "$SHARDED"
else
  na "blob name carries the engine when engines share shard numbers" "one engine"
fi

# 8: summary of failed and flaky on the run page
if [ -n "$RUNS_PW" ]; then
  [ -n "$(wf_has 'GITHUB_STEP_SUMMARY|report-summary|summary')" ] && ok "failed and flaky tests written to the job summary" \
    || fail "failed and flaky tests written to the job summary" PW-CI-05 "no step writes \$GITHUB_STEP_SUMMARY"
else
  na "failed and flaky tests written to the job summary" "no Playwright run found"
fi

# 9: browsers installed
INSTALL_ALL="$(wf_has 'playwright install(\s+--with-deps)?\s*($|&&|;|\|)')"
[ -z "$INSTALL_ALL" ] && ok "browser install names the browsers the job runs" \
  || fail "browser install names the browsers the job runs" PW-CI-07 "$INSTALL_ALL"

# 10: affected selection
ONLY_CHANGED="$(wf_has '--only-changed')"
[ -z "$ONLY_CHANGED" ] && ok "PR selection does not rely on --only-changed alone" \
  || fail "PR selection does not rely on --only-changed alone (it sees test files only)" PW-CI-02 "$ONLY_CHANGED"

# 11: one required check
if [ -n "$SHARDED" ] || [ -n "$(wf_has 'matrix:')" ]; then
  [ -n "$(wf_has 'if:\s*(\$\{\{\s*)?always\(\)')" ] && ok "a fixed-name aggregate job with if: always()" \
    || fail "a fixed-name aggregate job with if: always()" PW-CI-03 "matrix jobs change name with the shard count"
else
  na "a fixed-name aggregate job with if: always()" "no matrix"
fi

# 12: concurrency
if [ -n "$RUNS_PW" ]; then
  [ -n "$(wf_has '^concurrency:')" ] && ok "concurrency group set (PR cancels, push to main per SHA — read it)" \
    || fail "concurrency group set" PW-CI-09 "$RUNS_PW"
else
  na "concurrency group set" "no Playwright run found"
fi

# 13: scheduled suite has an owner
SCHEDULED="$(wf_has '^\s*schedule:')"
if [ -z "$SCHEDULED" ]; then
  na "a red scheduled run opens or updates an issue" "no schedule"
else
  [ -n "$(wf_has 'gh issue|issues:\s*write')" ] && ok "a red scheduled run opens or updates an issue" \
    || fail "a red scheduled run opens or updates an issue" PW-CI-10 "$SCHEDULED"
fi

# 14–16: config
if [ "${#CONFIGS[@]}" -eq 0 ]; then
  na "webServer not reused in CI" "no config found"
  na "forbidOnly in CI" "no config found"
  na "trace recorded on retry" "no config found"
else
  m="$(for c in "${CONFIGS[@]}"; do rg -n --no-messages 'reuseExistingServer:\s*true' "$c" | sed "s|^|$c:|"; done)"
  [ -z "$m" ] && ok "webServer not reused in CI (production build — read the command)" \
    || fail "webServer not reused in CI" PW-CI-08 "$m"
  m="$(configs_missing 'forbidOnly' "${CONFIGS[@]}")"
  [ -z "$m" ] && ok "forbidOnly in CI" || fail "forbidOnly in CI" PW-CFG-01 "$m"
  m="$(configs_missing "trace:\s*.*(on-first-retry|retain-on-failure|['\"]on['\"])" "${CONFIGS[@]}")"
  [ -z "$m" ] && ok "trace recorded on retry" || fail "trace recorded on retry" PW-RUN-02 "$m"
fi

cat <<'FIM'

What no grep proves, check by reading:
  1. each event runs its tier: PR and push affected, nightly secondary engines, weekly all (PW-CI-01)
  2. the affected plan falls back to the whole project on shared code, config, lockfile or an unmapped path (PW-CI-02)
  3. the aggregate job fails on failure and cancelled, and is the only required check (PW-CI-03)
  4. push to the default branch groups by SHA, so a merge never cancels the one before (PW-CI-09)
FIM

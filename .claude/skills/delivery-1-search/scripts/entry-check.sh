#!/usr/bin/env bash
# Entry check of delivery-1-search: the issue id is valid and the target is a git repository.
# Usage: bash entry-check.sh <board_id>        (from the target repository's root)
# Prints one `ok:` or `missing:` line per check; exit 0 when all hold, 1 otherwise.
set -uo pipefail

RUN_ID="${1:?usage: entry-check.sh <board_id>}"
FAILED=0
ok() { echo "ok: $1"; }
missing() { echo "missing: $1"; FAILED=1; }

if [[ "$RUN_ID" =~ ^[A-Za-z][A-Za-z0-9]*-[0-9]+$ || "$RUN_ID" =~ ^[0-9]+$ ]]; then
  ok "board id $RUN_ID is valid"
else
  missing "board id '$RUN_ID' is not an issue key (ST-67, 135)"
fi

if ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  ok "git repository at $ROOT"
  if [ "$ROOT" = "$(pwd -P)" ]; then
    ok "running from the repository root"
  else
    missing "not at the repository root ($ROOT)"
  fi
else
  missing "not inside a git repository"
fi

if [ "$FAILED" -ne 0 ]; then
  :
elif [ -d ".specs/$RUN_ID" ]; then
  ok "resumable: .specs/$RUN_ID exists; read plan.md and run.md, then continue"
else
  ok "new run: .specs/$RUN_ID does not exist yet; run-folder.sh creates it"
fi

exit "$FAILED"

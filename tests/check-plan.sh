#!/usr/bin/env bash
# Proves scripts/check_plan.py of the delivery-plan skill on a plan built in a temporary directory:
# one unit per task (PLAN-12), waits that follow the files (PLAN-05, PLAN-13), a row a worker can
# build from (PLAN-14), the shape of the tasks table (PLAN-06) and the waves it prints.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$REPO_DIR/plugins/tc96/skills/delivery-plan/scripts/check_plan.py"
PASSED=0; FAILED=0
started=$(date +%s)

ok()  { printf 'ok       check-plan: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad() { printf 'fail     check-plan: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
report() {
  printf 'check-plan: %d passed, %d failed in %ds\n' "$PASSED" "$FAILED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}

FIX="$(mktemp -d)"
trap 'rm -rf "$FIX"' EXIT
P="$FIX/project"; RUN="$P/docs/runs/complete-task"; SPEC="$P/docs/specs/complete-task.md"
mkdir -p "$RUN" "$P/docs/specs" "$P/src/tasks"
touch "$P/src/tasks/task-repository.ts" "$P/src/tasks/create-task.ts" "$P/src/routes.ts"

cat > "$SPEC" <<'EOF'
# Complete a task

## Rules

| # | Rule | Level | Proof (scenario) |
|---|---|---|---|
| AC-1 | Completing a task sets its completedAt | unit | `complete-task.feature @AC-1` |
EOF
cat > "$P/docs/specs/complete-task.feature" <<'EOF'
@spec-complete-task
Feature: Complete a task
  As a person with tasks
  I want to mark one as completed
  So that I see what is left

  Rule: AC-1 Completing a task sets its completedAt

    @AC-1
    Example: A task done today
      Given a task was created
      When the person completes it
      Then the task shows when it was completed
EOF
cat > "$RUN/criteria.md" <<'EOF'
# Criteria: complete-task

| ID | Row | Source | How checked |
|---|---|---|---|
| C-1 | Completing a task sets its completedAt | complete-task:AC-1 | `bun run bdd --tags "@spec-complete-task and @AC-1"` passes |
EOF

HEADER='| ID | Task | Serves | Write paths | Reads | Waits for | Done when |
|---|---|---|---|---|---|---|'
# shellcheck disable=SC2016 # the backticks of the three rows are Markdown, not a command
T1='| T-1 | Write the use-case that completes a task | complete-task:AC-1 | `src/tasks/complete-task.ts` (new), `test/tasks/complete-task.test.ts` (new) | `src/tasks/task-repository.ts`, `src/tasks/create-task.ts` | — | `bun test test/tasks/complete-task.test.ts && bun run typecheck` shows 3 pass |'
# shellcheck disable=SC2016
T2='| T-2 | Write the store query that saves completedAt | complete-task:AC-1 | `src/tasks/task-store.ts` (new), `src/tasks/task-store.test.ts` (new), `drizzle/*.sql` | `src/tasks/task-repository.ts` | — | `bun test src/tasks/task-store.test.ts && bun run typecheck` shows 2 pass |'
# shellcheck disable=SC2016
T3='| T-3 | Register the route that completes a task | complete-task:AC-1 | `src/routes.ts` | `src/tasks/complete-task.ts`, `src/routes.ts` | T-1 | `bun test test/routes.test.ts && bun run typecheck` shows 1 pass |'

plan() {  # task rows, one per argument
  { printf '# Tasks: complete-task\n\nContract: abc1234\n\n## Tree\n\nsrc/tasks/complete-task.ts (new)\n\n## Tasks\n\n%s\n' "$HEADER"; printf '%s\n' "$@"; } > "$RUN/tasks.md"
}
check() { python3 -I "$SCRIPT" "$RUN" "$SPEC" 2>&1; }
expect() {  # name, text the output holds; the check fails
  local out status; out=$(check); status=$?
  if [ "$status" = 1 ] && [[ "$out" == *"$2"* ]]; then ok "$1"; else bad "$1" "exit $status"$'\n'"$out"; fi
}

plan "$T1" "$T2" "$T3"
out=$(check); status=$?
if [ "$status" = 0 ] && [ -z "$out" ]; then ok "a plan of one unit per task, with its tests and a generated glob, passes"
else bad "a plan of one unit per task, with its tests and a generated glob, passes" "exit $status"$'\n'"$out"; fi

out=$(python3 -I "$SCRIPT" --waves "$RUN" 2>&1); status=$?
if [ "$status" = 0 ] && [[ "$out" == *"Wave 1: T-1, T-2"* && "$out" == *"Wave 2: T-3"* && "$out" == *"Waves: 2, widest 2, tasks 3"* ]]; then
  ok "--waves puts the tasks that wait for nothing in the first wave"
else bad "--waves puts the tasks that wait for nothing in the first wave" "exit $status"$'\n'"$out"; fi

plan "${T1/\`test\/tasks\/complete-task.test.ts\` (new)/\`src/tasks/task.ts\`}" "$T2" "$T3"
expect "a task that writes two files that are not tests is refused" "PLAN-12 task T-1 writes 2 files that are not tests"

plan "$T1" "$T2" "${T3/| T-1 |/| — |}"
expect "a task that reads a file another task writes, with no wait, is refused" "PLAN-13 task T-3 reads src/tasks/complete-task.ts, written by T-1"

plan "$T1" "${T2/| — | \`bun test src/| T-1 | \`bun test src}" "$T3"
expect "a wait for a task whose files are neither read nor written is refused" "PLAN-13 task T-2 waits for T-1 and reads or writes none of its files"

plan "${T1/\`src\/tasks\/task-repository.ts\`, \`src\/tasks\/create-task.ts\`/—}" "$T2" "$T3"
expect "a task that names no file to read is refused" "PLAN-14 task T-1 names no file to read"

plan "${T1/create-task.ts\` | — |/missing.ts\` | — |}" "$T2" "$T3"
expect "a file to read that no task writes and the repository lacks is refused" "PLAN-14 task T-1 reads src/tasks/missing.ts"

plan "$T1" "$T2" "${T3/\`src\/routes.ts\` | \`src\/tasks\/complete-task.ts\`/\`src/tasks/complete-task.ts\` | \`src/tasks/complete-task.ts\`}"
out=$(check)
if [[ "$out" != *"PLAN-05"* ]]; then ok "two tasks on one file pass when one waits for the other"
else bad "two tasks on one file pass when one waits for the other" "$out"; fi

plan "$T1" "${T2/\`src\/tasks\/task-store.ts\` (new)/\`src/tasks/complete-task.ts\`}" "$T3"
expect "two tasks on one file with no wait between them are refused" "PLAN-05 tasks T-1 and T-2 share src/tasks/complete-task.ts"

plan "${T1/| — | \`bun test test/| T-3 | \`bun test test}" "$T2" "$T3"
expect "tasks that wait for each other are refused" "wait for each other in a circle"

plan "${T1/| — | \`bun test test/| T-9 | \`bun test test}" "$T2" "$T3"
expect "a wait for an ID that is not a task is refused" "PLAN-05 task T-1 waits for T-9, which is not a task"

plan "${T1/bun test test\/tasks\/complete-task.test.ts \&\& bun run typecheck/bun run test:changed}" "$T2" "$T3"
expect "a Done when that runs the local scope is refused" "PLAN-06 task T-1 runs \`test:changed\`"

{ printf '# Tasks: complete-task\n\nContract: abc1234\n\n## Tasks\n\n| ID | Task | Serves | Write paths | Waits for | Done when |\n|---|---|---|---|---|---|\n'; } > "$RUN/tasks.md"
expect "a tasks table without the Reads column is refused" "PLAN-06 tasks table lacks the seven columns"

report

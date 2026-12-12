#!/usr/bin/env bash
# Decides a sprint attempt from its evaluation's `scores` block and the run's thresholds.
# Usage: bash gate.sh <sprint folder> <attempt>
# Exit: 0 pass, 1 fail, 2 unreadable input.
set -euo pipefail

SPRINT="${1:?usage: gate.sh <sprint folder> <attempt>}"
N="${2:?usage: gate.sh <sprint folder> <attempt>}"
THRESHOLDS="$SPRINT/../../thresholds"
[ -f "$THRESHOLDS" ] || { echo "error: no thresholds at $THRESHOLDS" >&2; exit 2; }

scores() {
  local file="$SPRINT/evaluation-$1.md"
  [ -f "$file" ] || return 1
  awk '/^```scores[[:space:]]*$/ {inside=1; next} inside && /^```/ {exit} inside' "$file" \
    | sed 's/[[:space:]]//g' | grep -E '^[a-z_]+=[0-9]+$' || true
}

value() { printf '%s\n' "$1" | awk -F= -v k="$2" '$1 == k {print $2; exit}'; }

CURRENT="$(scores "$N")" || { echo "error: no $SPRINT/evaluation-$N.md" >&2; exit 2; }
[ -n "$CURRENT" ] || { echo "error: evaluation-$N.md has no scores block" >&2; exit 2; }

CRITERIA="$(sed 's/#.*//; s/[[:space:]]//g' "$THRESHOLDS" | grep -E '^[a-z_]+=[0-9]+$')"
PASS=1
TOTAL=0
FAILED=""

passed="$(value "$CURRENT" checks_passed)"
total="$(value "$CURRENT" checks_total)"
if [ -z "$passed" ] || [ -z "$total" ]; then
  echo "contract checks   missing                FAIL"
  PASS=0
elif [ "$passed" -lt "$total" ] || [ "$total" -eq 0 ]; then
  echo "contract checks   $passed/$total                  FAIL"
  PASS=0
else
  echo "contract checks   $passed/$total                  ok"
fi

while IFS='=' read -r name min; do
  score="$(value "$CURRENT" "$name")"
  if [ -z "$score" ]; then
    printf '%-17s missing (min %s)       FAIL\n' "$name" "$min"
    PASS=0; FAILED="$FAILED $name"
    continue
  fi
  TOTAL=$((TOTAL + score))
  if [ "$score" -lt "$min" ]; then
    printf '%-17s %2s (min %s)             FAIL\n' "$name" "$score" "$min"
    PASS=0; FAILED="$FAILED $name"
  else
    printf '%-17s %2s (min %s)             ok\n' "$name" "$score" "$min"
  fi
done <<< "$CRITERIA"

echo "total             $TOTAL"

total_of() {
  local s t=0 name min score
  s="$(scores "$1")" || return 1
  while IFS='=' read -r name min; do
    score="$(value "$s" "$name")"; t=$((t + ${score:-0}))
  done <<< "$CRITERIA"
  echo "$t"
}

BEST=$N; BEST_TOTAL=$TOTAL
i=1
while [ "$i" -lt "$N" ]; do
  if t="$(total_of "$i")" && [ "$t" -gt "$BEST_TOTAL" ]; then BEST=$i; BEST_TOTAL=$t; fi
  i=$((i + 1))
done

if [ "$N" -gt 1 ] && PREVIOUS="$(scores $((N - 1)))" && [ -n "$PREVIOUS" ]; then
  prev_total="$(total_of $((N - 1)))"
  fell=""; repeated=""
  while IFS='=' read -r name min; do
    now="$(value "$CURRENT" "$name")"; before="$(value "$PREVIOUS" "$name")"
    [ -n "$now" ] && [ -n "$before" ] && [ "$now" -lt "$before" ] && fell="$fell $name"
    [ -n "$now" ] && [ -n "$before" ] && [ "$now" -lt "$min" ] && [ "$before" -lt "$min" ] && repeated="$repeated $name"
  done <<< "$CRITERIA"
  if [ "$TOTAL" -gt "$prev_total" ] && [ -z "$fell" ]; then trend=rose; elif [ "$TOTAL" -gt "$prev_total" ]; then trend=mixed; elif [ "$TOTAL" -eq "$prev_total" ]; then trend=flat; else trend=fell; fi
  echo "trend             $trend ($prev_total -> $TOTAL)"
  [ -n "$fell" ] && echo "fell             $fell"
  [ -n "$repeated" ] && echo "failed twice     $repeated"
  if [ "$BEST" -ne "$N" ]; then directive="restore attempt $BEST, then refine"
  elif { [ "$trend" = rose ] || [ "$trend" = mixed ]; } && [ -z "$repeated" ]; then directive=refine
  else directive=pivot; fi
else
  echo "trend             first attempt"
  directive=refine
fi

echo "best attempt      $BEST ($BEST_TOTAL)"
if [ "$PASS" -eq 1 ]; then
  echo "verdict           PASS"
  exit 0
fi
echo "verdict           FAIL:${FAILED:- contract}"
echo "directive         $directive"
exit 1

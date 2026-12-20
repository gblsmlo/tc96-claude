#!/usr/bin/env bash
set -eu
cp -R "$(dirname "$0")/files/." .
# Install before the agent runs: the eval sandbox gives Bash a read-only filesystem.
bun install --silent
git init -q
git add -A
git -c user.name=bench -c user.email=bench@example.invalid commit -qm "chore: scaffold"

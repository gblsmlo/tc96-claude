#!/usr/bin/env bash
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
cp -R "$here/../solo-complete-task/files/." .
if [ -d "$here/files" ]; then cp -R "$here/files/." .; fi
# Install before the agent runs: the eval sandbox gives Bash a read-only filesystem.
bun install --silent
git init -q
git add -A
git -c user.name=bench -c user.email=bench@example.invalid commit -qm "chore: scaffold"

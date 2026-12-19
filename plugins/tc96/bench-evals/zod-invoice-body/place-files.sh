#!/usr/bin/env bash
set -eu
cp -R "$(dirname "$0")/files/." .
# Install before the agent runs: the eval sandbox gives Bash a read-only filesystem.
bun install --silent

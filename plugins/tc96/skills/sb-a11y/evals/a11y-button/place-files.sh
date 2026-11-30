#!/usr/bin/env bash
set -euo pipefail

name="button"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="$1/apps/storybook/src/primitives/$name"

mkdir -p "$target"
cp "$here/fixtures/$name.stories.tsx" "$target/$name.stories.tsx"

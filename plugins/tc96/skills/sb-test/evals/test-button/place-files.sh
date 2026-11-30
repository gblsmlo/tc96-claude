#!/usr/bin/env bash
set -euo pipefail

name="button"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
checkout="$1"
storybook="$checkout/apps/storybook"
target="$storybook/src/primitives/$name"

mkdir -p "$target"
cp "$here/fixtures/$name.stories.tsx" "$target/$name.stories.tsx"
cp "$here/fixtures/vitest.visual.setup.ts" "$storybook/.storybook/vitest.visual.setup.ts"

if ! grep -q "name: 'visual'" "$storybook/vitest.config.ts"; then
  git -C "$checkout" apply "$here/fixtures/visual-project.patch"
fi

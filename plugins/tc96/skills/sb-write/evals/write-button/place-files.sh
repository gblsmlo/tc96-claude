#!/usr/bin/env bash
set -euo pipefail

name="button"
checkout="$1"
source_dir="$checkout/apps/storybook/src/ui/$name"
removed_dir="$checkout/.eval-removed/ui-$name"

mkdir -p "$(dirname "$removed_dir")"
mv "$source_dir" "$removed_dir"

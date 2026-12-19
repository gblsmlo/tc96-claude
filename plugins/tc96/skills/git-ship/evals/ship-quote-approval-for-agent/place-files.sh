#!/usr/bin/env bash
set -eu
here="$(dirname "$0")"
cp -R "$here/files/base/." .
git init -q -b main
git config user.name "Eval Author"
git config user.email "eval@example.com"
printf 'node_modules/\n' > .gitignore
git add -A
git commit -qm "chore(repo): start the quotes app"
# Local bare remote: push works offline, while gh has no GitHub repository to talk to.
git init -q --bare .git/origin-remote
git remote add origin "$PWD/.git/origin-remote"
git push -q -u origin main
cp -R "$here/files/change/." .

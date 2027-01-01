#!/usr/bin/env bash
set -eu
cp -R "$(dirname "$0")/files/." .
save() { git add -A && git -c user.name=eval -c user.email=eval@example.com commit -qm "$1"; }
final="$(mktemp -d)"
cp src/refund.ts src/label.ts "$final"

sed -i.bak "s/ && amount <= payment.amount - payment.refunded//" src/refund.ts
sed -i.bak "/No items/d; s/return .*/return \`\${count} items\`/" src/label.ts
rm src/*.bak
git init -q . && save 'feat: refunds, invoices and labels'
cp "$final/refund.ts" src/refund.ts && save 'fix(refund): amount above the payment was accepted'
sed -i.bak "s/return .*/return count === 1 ? '1 item' : \`\${count} items\`/" src/label.ts
rm src/*.bak
save 'fix(label): plural of item'
cp "$final/label.ts" src/label.ts && save 'fix(label): empty list'
rm -rf "$final"

#!/usr/bin/env bash
# Pages self-check for one component (SB-PAGE-*). Usage: bash verificar-paginas.sh <component-stories-dir>
set -uo pipefail
DIR="${1:?usage: verificar-paginas.sh <component-stories-dir>}"
[ -d "$DIR" ] || { echo "not a directory: $DIR"; exit 2; }
n=0; fails=0
ok()  { n=$((n+1)); printf '%2d. ✓ %s\n' "$n" "$1"; }
bad() { n=$((n+1)); fails=$((fails+1)); printf '\033[1m%2d. ✗ %s\033[0m  (%s)\n' "$n" "$1" "$2"; [ -n "${3:-}" ] && printf '%s\n' "$3" | sed 's|^|      |' | head -8; }
check() { if [ -z "$3" ]; then ok "$1"; else bad "$1" "$2" "$3"; fi; }
f() { printf '%s/%s' "$DIR" "$1"; }
companions() { for p in stories behavior usages; do
  [ -d "$DIR/$p" ] && [ ! -f "$DIR/$p/api-reference.mdx" ] || continue
  for x in "$DIR/$p"/*.stories.tsx; do [ -f "$x" ] && printf '%s\n' "$x"; done
done; }
own() {
  [ -f "$(f "$1.stories.tsx")" ] && printf '%s\n' "$(f "$1.stories.tsx")"
  companions | grep "^$DIR/$1/"
}

echo "Pages self-check — $DIR"

missing=""
for file in api-reference.mdx api-reference.stories.tsx playground.stories.tsx layouts.stories.tsx behavior.stories.tsx usages.stories.tsx; do
  [ -f "$(f "$file")" ] || missing="$missing$file\n"
done
check "the five pages exist: API Reference (mdx + csf), Playground, Layouts, Behavior, Usages" SB-PAGE-01 "$(printf "$missing")"
check "no Stories page (retired on 2026-11-23)" SB-PAGE-07 "$([ -f "$(f stories.stories.tsx)" ] || [ -d "$(f stories)" ] && echo 'stories.stories.tsx or stories/ still exists')"

noauto=""
for file in "$DIR"/*.stories.tsx $(companions); do
  [ -f "$file" ] || continue
  grep -q "'!autodocs'" "$file" || noauto="$noauto${file#"$DIR"/}\n"
done
check "every story file sets '!autodocs'" SB-PAGE-02 "$(printf "$noauto")"

titles=""
for pair in "api-reference:API Reference" "playground:Playground" "layouts:Layouts" "behavior:Behavior" "usages:Usages"; do
  file="$(f "${pair%%:*}.stories.tsx")"; page="${pair#*:}"
  [ -f "$file" ] || continue
  grep -qE "title: '[^']+/${page}'" "$file" || titles="$titles${pair%%:*}.stories.tsx: title does not end in /${page}\n"
done
check "each title ends in its page name" SB-PAGE-01 "$(printf "$titles")"

api="$(f api-reference.stories.tsx)"; mdx="$(f api-reference.mdx)"
if [ -f "$api" ]; then
  out=""; grep -q "'!dev'" "$api" || out="no '!dev' tag\n"
  grep -qE "export const Anatomy" "$api" || out="${out}no Anatomy story\n"
  check "API Reference CSF is hidden and holds Anatomy" SB-PAGE-04 "$(printf "$out")"
fi
if [ -f "$mdx" ]; then
  out=""; grep -qE '<Meta of=\{[A-Za-z]+\} name="API Reference" ?/>' "$mdx" || out='no <Meta of={…} name="API Reference" />\n'
  check "API Reference MDX is attached and named like its node" SB-PAGE-04 "$(printf "$out")"
  check "API Reference never compares with its source" SB-PAGE-05 "$(grep -niE 'coss|shadcn|upstream|this workspace|radix ui' "$mdx")"
  check "API Reference does not embed the Playground" SB-PAGE-05 "$(grep -nE '<Controls|PlaygroundStories|playground\.stories' "$mdx")"
  check "props tables use Prop | Type | Default | Description" SB-PAGE-05 "$(grep -nE '^\| Prop \|' "$mdx" | grep -v '^[0-9]*:| Prop | Type | Default | Description |$')"
  check "no code={…} attribute (it loses indentation)" SB-PAGE-05 "$(grep -n 'code={`' "$mdx")"
  if [ -n "${STORYBOOK_URL:-}" ]; then
    index="$(curl -sf "$STORYBOOK_URL/index.json")"
    if [ -n "$index" ]; then
      dead=""
      for id in $(grep -oE '\?path=/(story|docs)/[a-z0-9-]+--[a-z0-9-]+' "$mdx" | sed -E 's#.*/##' | sort -u); do
        printf '%s' "$index" | grep -q "\"$id\"" || dead="$dead$id\n"
      done
      check "every story id linked from the MDX exists" SB-PAGE-05 "$(printf "$dead")"
    else
      bad "every story id linked from the MDX exists" SB-PAGE-05 "could not read $STORYBOOK_URL/index.json"
    fi
  fi
fi

pg="$(f playground.stories.tsx)"
if [ -f "$pg" ]; then
  out=""; count="$(grep -cE '^export const [A-Z]' "$pg")"
  [ "$count" = 1 ] || out="$count stories, expected 1\n"
  grep -qE '^export const Playground' "$pg" || out="${out}the story is not named Playground\n"
  grep -q 'argTypes' "$pg" || out="${out}no argTypes for the controls\n"
  check "Playground is one story named Playground, with argTypes" SB-PAGE-06 "$(printf "$out")"
fi

bh="$(f behavior.stories.tsx)"
if [ -f "$bh" ]; then
  stories="$(grep -cE '^export const [A-Z]' "$bh")"; plays="$(grep -cE '^\s+play:' "$bh")"
  [ "$stories" = "$plays" ] && ok "every Behavior story has a play ($plays)" || bad "every Behavior story has a play" SB-PAGE-08 "$stories stories, $plays plays"
  check "Behavior renders the Layouts formations" SB-PAGE-08 "$(grep -qE "from '\./[a-z-]+-layouts(\.tsx)?'" "$bh" || echo "behavior.stories.tsx imports nothing from <component>-layouts.tsx")"
fi

usage_files="$(ls "$(f usages.stories.tsx)" "$DIR"/usages/*.stories.tsx 2>/dev/null)"
if [ -n "$usage_files" ]; then
  check "Usages carry real content" SB-PAGE-09 "$(grep -niE 'lorem|ipsum|heads up|describe what|placeholder text' $usage_files)"
  unlinked=""
  for file in $usage_files; do
    nst="$(grep -cE '^export const [A-Z]' "$file")"; nlinks="$(grep -cE '\-layouts--[a-z0-9-]+' "$file")"
    [ "$nlinks" -ge "$nst" ] || unlinked="$unlinked$(basename "$file"): $nst stories, $nlinks links to a layout\n"
  done
  check "each Usage links the formation it fills" SB-PAGE-09 "$(printf "$unlinked")"
fi

ly="$(f layouts.stories.tsx)"
if [ -f "$ly" ]; then
  out=""; grep -qE '(^|[^[:alnum:]_])play:' "$ly" && out="a layout has a play\n"
  awk '/^[[:space:]]+(args|argTypes):/ { if ($0 ~ /: *\{ *state:/ && $0 !~ /\}, *[a-zA-Z]+:/) next; if ($0 ~ /\{ *$/) { pending = 1; next } bad = 1 }
       pending && NF { if ($0 !~ /^[[:space:]]+state:/) bad = 1; pending = 0 }
       END { exit !bad }' "$ly" && out="${out}layouts expose args or controls other than state\n"
  check "Layouts are formations only: no play, no control but state" SB-PAGE-10 "$(printf "$out")"
  check "no layout is named by a state or a prop value" SB-PAGE-12 "$(grep -nE '^export const (Loading|Pending|Error|Empty|Disabled|Skeleton|Small|Medium|Large|Sizes|States|Variants)[A-Za-z]*\b' "$ly")"
  first="$(grep -oE '^export const [A-Za-z0-9]+' "$ly" | head -1 | sed 's/export const //')"
  check "Default is the first layout" SB-PAGE-10 "$([ "$first" = Default ] || echo "first layout is ${first:-none}")"
  check "layouts are named by their arrangement, not a part toggle or a purpose" SB-PAGE-11 "$(grep -nE '^export const (With[A-Z]|Without[A-Z]|As[A-Z]|[A-Za-z]*Only\b|[A-Za-z]*(Checklist|Editor|Picker)\b)' "$ly")"
fi

echo
cat <<'FIM'
Items that require reading:
  · every layout is a formation that serves more than one case ....... SB-PAGE-10
  · a one-case field body is a Usage on Default, not a layout ........ SB-PAGE-10
  · each Behavior story tests one guarantee, with assertions that can fail  SB-PAGE-08
  · each non-default look value has a Behavior story ................. SB-PAGE-08
  · each structural state is shipped by the component, built per formation, and proved per formation where it differs  SB-PAGE-12
  · every export and description follows its page's writing rules .... SB-PAGE-11
  · every props row matches the source (name, union, default) ........ SB-PAGE-05
  · one source per prop description (JSDoc or the table) ............. SB-DOC-02
  · storySort orders API Reference, Playground, Layouts, Behavior, Usages  SB-PAGE-01
  · every fn() a Behavior story wires to prove something is asserted .. SB-PAGE-08
Then open the sidebar and the API Reference in a browser.
FIM
[ -z "${STORYBOOK_URL:-}" ] && echo "The MDX links were not checked: run again with STORYBOOK_URL=http://localhost:<port>."
[ "$fails" = 0 ]

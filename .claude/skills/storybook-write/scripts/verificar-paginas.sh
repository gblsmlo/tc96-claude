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
for file in api-reference.mdx api-reference.stories.tsx playground.stories.tsx stories.stories.tsx; do
  [ -f "$(f "$file")" ] || missing="$missing$file\n"
done
for page in behavior usages; do
  [ -n "$(own "$page")" ] || missing="$missing$page.stories.tsx or $page/*.stories.tsx\n"
done
check "the required pages exist: API Reference (mdx + csf), Playground, Stories, Behavior, Usages (Layouts optional)" SB-PAGE-01 "$(printf "$missing")"

noauto=""
for file in "$DIR"/*.stories.tsx $(companions); do
  [ -f "$file" ] || continue
  grep -q "'!autodocs'" "$file" || noauto="$noauto${file#"$DIR"/}\n"
done
check "every story file sets '!autodocs'" SB-PAGE-02 "$(printf "$noauto")"

titles=""
for pair in "api-reference:API Reference" "playground:Playground" "stories:Stories" "behavior:Behavior" "usages:Usages" "layouts:Layouts"; do
  page="${pair#*:}"
  for file in $(own "${pair%%:*}"); do
    grep -qE "title: '[^']+/${page}'" "$file" || titles="$titles${file#"$DIR"/}: title does not end in /${page}\n"
  done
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

stfiles="$(own stories)"
if [ -n "$stfiles" ]; then
  out=""
  for st in $stfiles; do
    nstories="$(grep -cE '^export const [A-Z]' "$st")"; rel="${st#"$DIR"/}"
    if [ "$nstories" -gt 1 ]; then tr '\n' ' ' < "$st" | grep -qE 'controls:\s*\{[^}]*exclude' || out="${out}$rel: no parameters.controls.exclude for the prop that names the stories\n"; fi
    grep -qE '(^|[^[:alnum:]_])play:' "$st" && out="${out}$rel: a story has a play\n"
    grep -qE '\.map\(' "$st" && out="${out}$rel: a .map() render looks like a gallery\n"
  done
  check "Stories fix their prop, no play, no gallery" SB-PAGE-07 "$(printf "$out")"
fi

bhfiles="$(own behavior)"
if [ -n "$bhfiles" ]; then
  stories=0; plays=0
  for bh in $bhfiles; do
    stories=$((stories + $(grep -cE '^export const [A-Z]' "$bh"))); plays=$((plays + $(grep -cE '^\s+play:' "$bh")))
  done
  [ "$stories" = "$plays" ] && ok "every Behavior story has a play ($plays)" || bad "every Behavior story has a play" SB-PAGE-08 "$stories stories, $plays plays"
fi

usfiles="$(own usages)"
[ -n "$usfiles" ] && check "Usages carry real content" SB-PAGE-09 "$(grep -HniE 'lorem|ipsum|heads up|describe what|placeholder text' $usfiles)"

ly="$(f layouts.stories.tsx)"
if [ -f "$ly" ]; then
  out=""; grep -qE '(^|[^[:alnum:]_])play:' "$ly" && out="a layout has a play\n"
  grep -qE '^\s+(args|argTypes):' "$ly" && out="${out}layouts expose args or controls\n"
  check "Layouts change structure only: no play, no controls" SB-PAGE-10 "$(printf "$out")"
fi

echo
cat <<'FIM'
Items that require reading:
  · each Stories story differs only by the arg that names it ......... SB-PAGE-07
  · Layouts never repeat the base composition ........................ SB-PAGE-10
  · each Behavior story tests one guarantee, with assertions that can fail  SB-PAGE-08
  · every props row matches the source (name, union, default) ........ SB-PAGE-05
  · one source per prop description (JSDoc or the table) ............. SB-DOC-02
  · storySort orders API Reference, Playground, Stories, Behavior, Usages, Layouts  SB-PAGE-01
  · an element swap (render) is a Layouts story, not a Stories value ... SB-PAGE-10
  · every fn() a Behavior story wires to prove something is asserted .. SB-PAGE-08
Then open the sidebar and the API Reference in a browser.
FIM
[ -z "${STORYBOOK_URL:-}" ] && echo "The MDX links were not checked: run again with STORYBOOK_URL=http://localhost:<port>."
[ "$fails" = 0 ]

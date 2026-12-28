#!/usr/bin/env bash
# Convert Markdown files to standalone HTML with pandoc: one self-contained file
# each, with a table of contents, a sans-serif font and a readable line length.
# Each foo-bar.md becomes foo-bar.html next to it (overwriting it), titled
# "foo bar". That title shows on the page only if the document has no top-level
# heading of its own; otherwise it is just the browser tab's.
#
# Usage: md2html.sh FILE.md [FILE.md ...]
# Needs: pandoc
set -euo pipefail

usage="usage: $(basename "$0") FILE.md [FILE.md ...]"
case "${1-}" in
  "") echo "$usage" >&2; exit 2 ;;
  -h|--help) echo "$usage"; exit 0 ;;
esac

if ! command -v pandoc >/dev/null; then
  echo "md2html: pandoc is not installed" >&2
  exit 1
fi

# Goes in after pandoc's default styles, so these win. The contents list sits
# above the text in a narrow window and in a fixed left column in a wide one.
style() {
  cat <<'CSS'
<style>
  *, *::before, *::after { box-sizing: border-box; }
  body {
    font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Noto Sans", Arial, sans-serif;
    line-height: 1.55;
    max-width: 52rem;
    margin: 0 auto;
    padding: 2rem 1.25rem;
    overflow-wrap: break-word;
  }
  img, svg, video { max-width: 100%; height: auto; }
  pre { overflow-x: auto; }
  table { display: block; max-width: 100%; overflow-x: auto; }
  nav#TOC { font-size: 0.9rem; line-height: 1.4; }
  nav#TOC ul { list-style: none; padding-left: 1rem; }
  nav#TOC > ul { padding-left: 0; }
  @media screen and (min-width: 70rem) {
    body:has(> nav#TOC) { max-width: none; padding-left: 20rem; }
    body:has(> nav#TOC) > :not(nav#TOC) { max-width: 52rem; }
    nav#TOC {
      position: fixed; top: 0; left: 0; bottom: 0; width: 18rem;
      margin: 0; padding: 2rem 1.25rem; overflow-y: auto;
      border-right: 1px solid #ddd;
    }
  }
</style>
CSS
}

status=0
for src in "$@"; do
  if [[ ! -f "$src" ]]; then
    echo "md2html: not a file: $src" >&2
    status=1
    continue
  fi

  dir="$(dirname "$src")"
  base="$(basename "$src")"
  stem="${base%.*}"
  title="${stem//[-_]/ }"
  out="$dir/$stem.html"

  if [[ "$out" -ef "$src" ]]; then
    echo "md2html: already HTML, skipping: $src" >&2
    status=1
    continue
  fi

  # Ask pandoc, not grep: a "# comment" in a code block is not a heading.
  if ! body="$(pandoc "$src" -f gfm -t html)"; then
    status=1
    continue
  fi
  title_key=title
  [[ "$body" == *"<h1"* ]] && title_key=pagetitle

  # --resource-path: images are relative to the document, not to where this runs.
  pandoc "$src" -f gfm -s --embed-resources --resource-path="$dir" \
    --toc --toc-depth=3 -H <(style) \
    --metadata "$title_key=$title" -o "$out" \
    && echo "$out" || status=1
done
exit "$status"

#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Oriol Rius
#
# Renders the PlantUML diagrams of the docs site with plantuml.joor.net.
#   ./render.sh              every *.puml (not the theme)
#   ./render.sh systems.puml only these
# The server cannot read local files, so the theme's !include is inlined.
# Output: ../public/diagrams/<name>.svg (the page shows it) and <name>.png
# in $PREVIEW_DIR (default /tmp), to look at it. Needs curl and jq.
set -euo pipefail
cd "$(dirname "$0")"
API=${PLANTUML_API_BASE:-https://plantuml.joor.net}
OUT=../public/diagrams
PREVIEW_DIR=${PREVIEW_DIR:-/tmp}
THEME=puml-theme-oriolrius.puml
mkdir -p "$OUT"
[ $# -gt 0 ] || set -- $(ls *.puml | grep -v "^$THEME$")
for f in "$@"; do
  name=${f%.puml}
  src=$(awk -v t="$THEME" '$0 == "!include " t { while ((getline l < t) > 0) print l; next } { print }' "$f")
  for fmt in svg png; do
    dest="$OUT/$name.svg"; [ $fmt = png ] && dest="$PREVIEW_DIR/$name.png"
    jq -n --arg s "$src" --arg f "$fmt" '{source: $s, format: $f}' |
      curl -fsS -X POST "$API/api/v1/render" -H 'content-type: application/json' --data-binary @- -o "$dest"
  done
  echo "ok $OUT/$name.svg"
done

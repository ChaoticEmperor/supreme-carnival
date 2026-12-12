#!/usr/bin/env bash
# Writes the two files that follow from the palette (art_src/lib/palette.sculta), so
# that it is the only place a colour is ever written down:
#   game/scripts/data/palette.gd   the same colours for the game's scripts (Palette.GRASS_SUN)
#   art_src/ref_palette.sculta     the reference sheet with one tile per colour
# tools/build_assets.sh runs this first.
set -u
cd "$(dirname "$0")/.." || exit 1
src=art_src/lib/palette.sculta
{
  echo "class_name Palette"
  echo "extends RefCounted"
  echo "## The project's colours, for the game's scripts. Written by tools/build_palette.sh"
  echo "## from art_src/lib/palette.sculta, the one place colours are defined; do not edit"
  echo "## this file by hand. A model uses pal_grass_sun(); a script uses Palette.GRASS_SUN."
  echo
  sed -n -E 's/^def pal_([a-z0-9_]+)\(\) = \(([0-9.]+), ([0-9.]+), ([0-9.]+)\).*/\1 \2 \3 \4/p' "$src" |
  while read -r name r g b; do
    echo "const $(echo "$name" | tr '[:lower:]' '[:upper:]'): Color = Color($r, $g, $b)"
  done
} > game/scripts/data/palette.gd.new
cmp -s game/scripts/data/palette.gd.new game/scripts/data/palette.gd 2>/dev/null \
  && rm game/scripts/data/palette.gd.new || mv game/scripts/data/palette.gd.new game/scripts/data/palette.gd
{
  echo "# Reference only, not a game model: one tile per palette colour, in the order of"
  echo "# lib/palette.sculta, eight to a row, first colour at the far left of the back row."
  echo "# This file is written by tools/build_palette.sh from the palette; do not edit it by hand."
  echo
  i=0
  sed -n -E 's/^def (pal_([a-z0-9_]+))\(\).*/\1 \2/p' "$src" |
  while read -r macro name; do
    x="$(awk -v i="$i" 'BEGIN { printf "%.1f", (i % 8) * 1.2 }')"
    y="$(awk -v i="$i" 'BEGIN { printf "%.1f", -int(i / 8) * 1.2 }')"
    echo "ref_palette_mesh_$name = paint(box(1.0, 1.0, 0.2, z0=0, at=($x, $y, 0)), $macro())"
    i=$((i + 1))
  done
} > art_src/ref_palette.sculta.new
cmp -s art_src/ref_palette.sculta.new art_src/ref_palette.sculta \
  && rm art_src/ref_palette.sculta.new || mv art_src/ref_palette.sculta.new art_src/ref_palette.sculta

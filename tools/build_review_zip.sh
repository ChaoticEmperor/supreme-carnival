#!/usr/bin/env bash
# Packs everything a reviewer needs to judge the assets into one zip:
#   catalogue/  the catalogue page as shown at /assets/ (page, pictures, turnable models)
#   source/     the Sculta scripts, shared macros, specs and pose tables they are built from
#   pipeline/   the validator and the picture tools
#   README.txt  what is where
# Usage: tools/build_review_zip.sh <out.zip>     (run from anywhere; needs "zip")
set -u
cd "$(dirname "$0")/.." || exit 1
out="${1:-build/assets_review.zip}"
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac
command -v zip >/dev/null 2>&1 || { echo "The zip program is not installed." >&2; exit 1; }
[ -f art_out/index.html ] || { echo "art_out/index.html is missing: run tools/build_assets.sh first." >&2; exit 1; }

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/catalogue/view" "$work/source" "$work/pipeline" "$(dirname "$out")"
cp art_out/index.html art_out/*.png art_out/catalogue.tsv "$work/catalogue/"
cp art_out/view/*.glb "$work/catalogue/view/"
cp -r art_src/. "$work/source/"
cp tools/validate_asset.gd tools/validate_asset.sh tools/build_assets.sh tools/build_catalogue.sh \
   tools/render_views.gd tools/render_lineup.gd tools/render_contact_sheet.gd "$work/pipeline/"
[ -f tools/render_compare.gd ] && cp tools/render_compare.gd "$work/pipeline/"
cp docs/ART_DIRECTION.md docs/CHARACTERS.md "$work/"
cat > "$work/README.txt" <<TEXT
Asset review pack, made $(date -u +%Y-%m-%d) from commit $(git rev-parse --short HEAD 2>/dev/null || echo unknown).

catalogue/index.html     open this: every model with its pictures
catalogue/<name>_views.png        four views drawn by the game engine
catalogue/<name>_silhouette.png   black shape, enlarged and at game size
catalogue/<name>_anim_*.png       animation strips
catalogue/view/<name>.glb         the model itself
catalogue/catalogue.tsv           name, triangles, size
source/<name>.sculta     the script each model is built from
source/lib/              macros shared by the scripts (palette, kit, env, character)
source/specs/<name>.md   what each model should be, with size and triangle limits
source/anim/             pose tables for the animations
pipeline/                the validator and the tools that draw the pictures
ART_DIRECTION.md, CHARACTERS.md   the look that is wanted and how characters are put together
TEXT
rm -f "$out"
(cd "$work" && zip -q -r "$out" .) || { echo "The zip could not be written." >&2; exit 1; }
echo "Review pack: $out ($(du -h "$out" | cut -f1))"

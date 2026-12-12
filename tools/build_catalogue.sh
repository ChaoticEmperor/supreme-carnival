#!/usr/bin/env bash
# Writes the asset catalogue: one web page that shows every model.
#
#   tools/build_catalogue.sh      writes art_out/index.html
#
# tools/build_assets.sh runs this at the end of every build. For each model in
# art_out/ the page shows its preview picture, a viewer in which the model can be
# turned (Google's <model-viewer>, loaded from the internet, version below), its
# triangle count and size, and how often its generator was changed, with the dates,
# taken from Git. The page is published with the web test build, under /assets/.
#
# The numbers come from the files the validator writes (build/asset_reports/<name>.txt)
# and are kept in art_out/catalogue.tsv, so the page can be rebuilt without Sculta.

set -euo pipefail
export LC_ALL=C
cd "$(dirname "${BASH_SOURCE[0]}")/.."

MODEL_VIEWER_VERSION="4.4.0"     # also listed in docs/VERSIONS.md
DATA="art_out/catalogue.tsv"
PAGE="art_out/index.html"

case "${1:-}" in
	-h | --help | help)
		sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
		exit 0
		;;
esac

mkdir -p art_out
touch "$DATA"

# 1. Refresh the numbers of every model that has a fresh report.
for model in art_out/*.glb; do
	[ -f "$model" ] || continue
	name="$(basename "$model" .glb)"
	summary="build/asset_reports/$name.txt"
	[ -f "$summary" ] || continue
	tris="$(sed -n 's/^tris=//p' "$summary")"
	size="$(sed -n 's/^size=//p' "$summary")"
	grep -v "^$name	" "$DATA" > "$DATA.new" || true
	printf '%s\t%s\t%s\n' "$name" "$tris" "$size" >> "$DATA.new"
	sort "$DATA.new" > "$DATA"
	rm -f "$DATA.new"
done
# Forget models that no longer exist.
while IFS=$'\t' read -r name _; do
	[ -f "art_out/$name.glb" ] || { grep -v "^$name	" "$DATA" > "$DATA.new" || true; mv "$DATA.new" "$DATA"; }
done < "$DATA"

# 2. Write the page.
count="$(wc -l < "$DATA" | tr -d ' ')"
{
	# Trials of the look, if their pictures were drawn (tools/build_assets.sh).
	trials=""
	if [ -f art_out/style_target_1.7.png ]; then
		trials='<h2>Style target (docs/STYLE_BIBLE.md)</h2>
<p class="note">A standalone scene that shows the look the whole game is to have: coast cottage, cliff blocks, pines, autumn bushes, dock, stylized water, warm sun and cool shadows. First from further back, then from the game camera. Not rolled out to the game yet.</p>
<img class="sheet" src="style_target_1.7.png" alt="The style target from further back" loading="lazy">
<img class="sheet" src="style_target_1.0.png" alt="The style target from the game camera" loading="lazy">'
	fi
	if [ -f art_out/island_study.png ]; then
		trials="$trials"'<h2>Island study (docs/STYLE_BIBLE.md)</h2>
<p class="note">A small island put together model by model after one of the owner&#39;s reference pictures, to measure how close the untextured low-poly pipeline comes to it. A study, not part of the game.</p>
<img class="sheet" src="island_study.png" alt="The island study as the browser and phone draw it" loading="lazy">'
		if [ -f art_out/island_study_ultra.png ]; then
			trials="$trials"'<p class="note">The same scene with the PC-only effects: shading in crevices, bounced light, glow.</p>
<img class="sheet" src="island_study_ultra.png" alt="The island study with the PC-only effects" loading="lazy">'
		fi
	fi
	if [ -f art_out/compare_look_wide.png ]; then
		trials="$trials"'<h2>Trial of the look: stylized house and pine</h2>
<p class="note">Upper row: the models as they are in the game. Lower row: the trial versions (names ending in _s), which are not used in the game. Both rows are seen from the game camera&#39;s angle, on grass, in the game&#39;s daylight.</p>
<img class="sheet" src="compare_look_wide.png" alt="Pine and house, current above and stylized below" loading="lazy">'
	fi
	cat <<HEAD
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Asset catalogue</title>
<script type="module" src="https://unpkg.com/@google/model-viewer@$MODEL_VIEWER_VERSION/dist/model-viewer.min.js"></script>
<style>
  body { font-family: system-ui, sans-serif; margin: 0; padding: 1rem; background: #23262b; color: #e8e8e8; }
  h1 { margin: 0 0 0.25rem; font-size: 1.4rem; }
  p.note { margin: 0 0 1rem; color: #a9adb5; }
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 1rem; }
  .card { background: #2f333a; border-radius: 8px; padding: 0.75rem; }
  .card h2 { margin: 0 0 0.5rem; font-size: 1.05rem; font-family: ui-monospace, monospace; }
  .views { display: grid; grid-template-columns: 1fr 1fr; gap: 0.5rem; }
  .views img, model-viewer { width: 100%; aspect-ratio: 1; background: #e9ecf4; border-radius: 6px; display: block; }
  dl { display: grid; grid-template-columns: auto 1fr; gap: 0.15rem 0.75rem; margin: 0.6rem 0 0; font-size: 0.9rem; }
  dt { color: #a9adb5; } dd { margin: 0; }
  p.clip { margin: 0.7rem 0 0.3rem; font-size: 0.85rem; color: #a9adb5; }
  a.export { display: inline-block; padding: 10px 18px; border-radius: 6px; background: #3b82c4; color: #fff; text-decoration: none; font-weight: 600; margin-right: 10px; }
  img.sheet { width: 100%; border-radius: 6px; display: block; }
</style>
</head>
<body>
<h1>Asset catalogue</h1>
<p><a class="export" href="assets_review.zip" download>Export everything as a zip</a> <span class="note">Page, pictures, models, the Sculta scripts and specs, and the validator: one file to hand to a reviewer. (Made when the web page is built; the link does nothing in a local copy.)</span></p>
<p class="note">$count models. Each is built from its script in art_src/. Drag a model on the right to turn it. Revisions are the changes to the model's script recorded in Git.</p>
$trials
<div class="grid">
HEAD
	while IFS=$'\t' read -r name tris size; do
		[ -n "$name" ] || continue
		generator="art_src/$name.sculta"
		revisions="$(git log --format='%ad' --date=short -- "$generator" 2>/dev/null | sort -u | tr '\n' ' ')"
		changes="$(git log --oneline -- "$generator" 2>/dev/null | wc -l | tr -d ' ')"
		if ! git diff --quiet HEAD -- "$generator" 2>/dev/null || ! git ls-files --error-unmatch "$generator" >/dev/null 2>&1; then
			changes=$((changes + 1))
			revisions="$revisions(newest not yet committed)"
		fi
		kind="game model"
		case "$name" in ref_*) kind="reference sheet, not in the game" ;; esac
		# The game engine's own picture where there is one; Sculta's preview otherwise.
		views="$name.png"
		views_note="Sculta's preview (this model is not in the game)"
		if [ -f "art_out/${name}_views.png" ]; then
			views="${name}_views.png"
			views_note="drawn by the game engine: front, right side, top, three-quarter"
		fi
		silhouette_row=""
		if [ -f "art_out/${name}_silhouette.png" ]; then
			silhouette_row="<dt>Silhouette</dt><dd><img class=\"sheet\" src=\"${name}_silhouette.png\" alt=\"Black silhouette of $name\" loading=\"lazy\"><br>Left: enlarged. Right: as small as in the game. It should be recognisable in both.</dd>"
		fi
		cat <<CARD
<div class="card">
<h2>$name</h2>
<div class="views">
<img src="$views" alt="Four views of $name, $views_note" loading="lazy">
<model-viewer src="view/$name.glb" camera-controls auto-rotate shadow-intensity="0.6" exposure="1" alt="$name, turnable"></model-viewer>
</div>
<dl>
<dt>Kind</dt><dd>$kind</dd>
$silhouette_row
<dt>Left picture</dt><dd>$views_note</dd>
<dt>Triangles</dt><dd>$tris</dd>
<dt>Size</dt><dd>$size m</dd>
<dt>Revisions</dt><dd>$changes</dd>
<dt>Changed on</dt><dd>$revisions</dd>
</dl>
CARD
		if [ -f "art_out/${name}_lineup.png" ]; then
			printf '<p class="clip">Characters put together from this kit. Far left: the box zombie, for comparison. Top row: one villager of each archetype. Bottom row: the same archetypes as zombies, other seeds, walking.</p>\n<img class="sheet" src="%s" alt="Line-up of modular characters" loading="lazy">\n' "${name}_lineup.png"
		fi
		for sheet in art_out/"$name"_anim_*.png; do
			[ -f "$sheet" ] || continue
			clip="$(basename "$sheet" .png)"
			printf '<p class="clip">Animation: %s (side view above, front view below, grey block = 1.8 m)</p>\n<img class="sheet" src="%s" alt="Contact sheet of %s" loading="lazy">\n' "${clip#*_anim_}" "$(basename "$sheet")" "$clip"
		done
		printf '</div>\n'

	done < "$DATA"
	printf '</div>\n</body>\n</html>\n'
} > "$PAGE"
echo "Catalogue: $PAGE ($count models)."

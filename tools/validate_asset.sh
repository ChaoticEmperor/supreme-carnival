#!/usr/bin/env bash
# Checks built models against the project's rules. Works from any folder.
#
#   tools/validate_asset.sh                 checks every model that has a build report
#   tools/validate_asset.sh prop_crate_a    checks one model
#
# tools/build_assets.sh runs this after every build; a model is not done while this
# reports a failure (rule 17). The checks, for every model:
#   - its name is category_name_variant, and its parts are named <name>_mesh,
#     <name>_mesh_<piece>, <name>_colonly or <name>_navmesh
#   - every part is one closed shape with its faces pointing outward
#   - the triangle count is within the spec's "tris_max"
#   - the size matches the spec's "size", and the model stands on its origin
#   - every face has a colour from art_src/lib/palette.sculta (a face that lost its
#     colour is plain white, which is not in the palette)
# The spec is art_src/specs/<name>.md. Models whose name starts with ref_ are
# reference sheets: they need no spec, only closed parts and palette colours.
#
# The checks themselves are in tools/validate_asset.gd and are run by Godot, because
# Godot can read both the report and the model file. Needs GODOT_BIN (see godot_env.sh).

set -euo pipefail

case "${1:-}" in
	-h | --help | help)
		sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
		exit 0
		;;
esac

. "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

names=()
if [ "$#" -gt 0 ]; then
	names=("$@")
else
	for report in build/asset_reports/*.json; do
		[ -f "$report" ] && names+=("$(basename "$report" .json)")
	done
fi
if [ "${#names[@]}" -eq 0 ]; then
	echo "No built models to check (run tools/build_assets.sh first)."
	exit 0
fi

result=0
output="$("$GODOT" --headless --path "$ROOT_DIR/game" -s "$ROOT_DIR/tools/validate_asset.gd" -- "$ROOT_DIR" "${names[@]}" 2>&1)" || result=$?
lines="$(printf '%s\n' "$output" | grep -E '^  (valid|INVALID)|SCRIPT ERROR|Parse Error' || true)"
[ -n "$lines" ] && printf '%s\n' "$lines"
if [ -z "$lines" ] || printf '%s\n' "$lines" | grep -q 'SCRIPT ERROR\|Parse Error'; then
	echo "The validator itself did not run properly. Its full output:" >&2
	printf '%s\n' "$output" >&2
	exit 1
fi
if [ "$result" -ne 0 ]; then
	echo "VALIDATION FAILED. Fix the lines marked INVALID above." >&2
	exit 1
fi
echo "All models passed the validator."

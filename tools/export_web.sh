#!/usr/bin/env bash
# Builds the web test version of the game. Works from any folder.
#
#   tools/export_web.sh          makes build/web/index.html and the files beside it
#   tools/export_web.sh serve    builds, then serves it at http://localhost:8060
#                                (needs python3; stop it with Ctrl+C)
#
# The web version is only for quick looks at the game in a browser. It always uses
# Godot's Compatibility (OpenGL) renderer, so its frame rate says nothing about the
# Android game. Judge performance with the APK (tools/export_android.sh debug).
#
# A browser cannot open the game from a downloaded file; it has to come from a web
# server. GitHub Pages does that for the copy on the main branch
# (.github/workflows/web.yml).
#
# Needs Godot's export templates for the same Godot version (the two files
# web_nothreads_debug.zip and web_nothreads_release.zip are enough).

set -euo pipefail

MODE="${1:-build}"
case "$MODE" in
	build | serve) ;;
	-h | --help | help)
		sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
		exit 0
		;;
	*)
		sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2
		exit 2
		;;
esac

. "$(dirname "${BASH_SOURCE[0]}")/godot_env.sh"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME_DIR="$ROOT_DIR/game"
OUT_DIR="$ROOT_DIR/build/web"
LOG="$ROOT_DIR/build/export_web.log"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"
printf 'Building the web version with preset "Web".\n'
status=0
"$GODOT" --headless --path "$GAME_DIR" --export-debug "Web" "$OUT_DIR/index.html" >"$LOG" 2>&1 || status=$?

if [ "$status" -ne 0 ] || [ ! -s "$OUT_DIR/index.html" ] || [ ! -s "$OUT_DIR/index.wasm" ] \
	|| [ ! -s "$OUT_DIR/index.pck" ]; then
	printf 'BUILD FAILED. Godot said:\n' >&2
	grep -E 'ERROR|error|template|No export' "$LOG" | head -n 15 >&2 || true
	printf 'Full log: %s\n' "$LOG" >&2
	printf 'If export templates are missing: Godot editor > Editor > Manage Export Templates.\n' >&2
	exit 1
fi

printf 'BUILD OK: %s\n' "$OUT_DIR/index.html"
if [ "$MODE" = "serve" ]; then
	printf 'Open http://localhost:8060 in a browser. Stop with Ctrl+C.\n'
	cd "$OUT_DIR"
	exec python3 -m http.server 8060
fi
printf 'To try it on this computer:  tools/export_web.sh serve\n'

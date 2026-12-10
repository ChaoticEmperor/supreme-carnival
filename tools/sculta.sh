#!/usr/bin/env bash
# Runs Sculta, the 3D modelling tool. Every script in this project starts Sculta through
# this file, so there is one place that knows where Sculta lives. Examples:
#
#   tools/sculta.sh --version
#   tools/sculta.sh eval --scene --out crate.glb --render crate.png art_src/prop_crate_a.sculta
#
# It uses the native build in .tools/sculta/ when there is one, otherwise the npm
# (WebAssembly) build in .tools/sculta-npm/. If neither is installed yet, it runs
# tools/setup_sculta.sh first. Set SCULTA_USE_NPM=1 to use the npm build on purpose.
#
# Do not use "npx sculta-3d" in this project: that downloads an older build.
set -u

TOOLS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$TOOLS")"
PROGRAM="${SCULTA_PROGRAM:-sculta}"   # tools/sculta_mcp.sh sets this to "sculta-mcp"

# Starts the program if it is installed. If it is not, this returns and we install it below.
start_sculta() {
  local native="$REPO/.tools/sculta/bin/$PROGRAM"
  local npm="$REPO/.tools/sculta-npm/node_modules/sculta-3d/bin/$PROGRAM.mjs"
  if [ -x "$native.exe" ]; then native="$native.exe"; fi   # Windows
  if [ "${SCULTA_USE_NPM:-0}" != "1" ] && [ -x "$native" ]; then exec "$native" "$@"; fi
  if [ -f "$npm" ] && command -v node >/dev/null 2>&1; then exec node "$npm" "$@"; fi
}

start_sculta "$@"

# Not installed yet. Setup must not read our input or write to our output, because
# the MCP server uses both to talk to its client.
bash "$TOOLS/setup_sculta.sh" </dev/null 1>&2 || exit 1
start_sculta "$@"

echo "[sculta] Sculta is still not installed after setup. Read the messages above." >&2
exit 1

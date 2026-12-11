#!/usr/bin/env bash
# Runs Sculta, the 3D modelling tool. Every script in this project starts Sculta through
# this file, so there is one place that knows where Sculta lives. Examples:
#
#   tools/sculta.sh --version
#   tools/sculta.sh spec
#   tools/sculta.sh eval --scene --render build/try.png art_src/selftest/pipeline_check.sculta
#
# To build one of the game's models by hand, use "tools/build_assets.sh <name>" instead
# (for example tools/build_assets.sh prop_crate_a). It puts the shared files from
# art_src/lib/ in front of the generator, which a generator needs and Sculta cannot do
# by itself, and it writes into art_out/. Sculta does not create folders: the folder
# of --out and --render must exist already (build/ exists after tools/run_tests.sh or
# tools/build_assets.sh has run once).
#
# It uses the native build in .tools/sculta/ when there is one, otherwise the npm
# (WebAssembly) build in .tools/sculta-npm/. A build is only used when
# tools/setup_sculta.sh has checked it and it comes from the locked commit; otherwise
# setup runs first (it installs, or installs again after the locked commit changed).
# Set SCULTA_USE_NPM=1 to use the npm build on purpose.
#
# Do not use "npx sculta-3d" in this project: that downloads an older build.
set -u

TOOLS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$TOOLS")"
PROGRAM="${SCULTA_PROGRAM:-sculta}"   # tools/sculta_mcp.sh sets this to "sculta-mcp"

# The locked commit, read from the one place it is written down.
LOCKED="$(sed -n 's/^SCULTA_COMMIT="\([0-9a-f]*\)".*/\1/p' "$TOOLS/setup_sculta.sh" | head -n 1)"

# True when setup has checked the install in the given folder against the locked commit.
checked() {
  [ -n "$LOCKED" ] && [ -f "$1/installed_commit.txt" ] \
    && [ "$(tr -d '[:space:]' < "$1/installed_commit.txt")" = "$LOCKED" ]
}

# Starts the program if it is installed. If it is not, this returns and we install it below.
start_sculta() {
  local native="$REPO/.tools/sculta/bin/$PROGRAM"
  local npm="$REPO/.tools/sculta-npm/node_modules/sculta-3d/bin/$PROGRAM.mjs"
  if [ -x "$native.exe" ]; then native="$native.exe"; fi   # Windows
  if [ "${SCULTA_USE_NPM:-0}" != "1" ] && [ -x "$native" ] && checked "$REPO/.tools/sculta"; then
    exec "$native" "$@"
  fi
  if [ -f "$npm" ] && command -v node >/dev/null 2>&1 && checked "$REPO/.tools/sculta-npm"; then
    exec node "$npm" "$@"
  fi
}

start_sculta "$@"

# Not installed yet, or not checked yet. Setup must not read our input or write to our output, because
# the MCP server uses both to talk to its client.
bash "$TOOLS/setup_sculta.sh" </dev/null 1>&2 || exit 1
start_sculta "$@"

echo "[sculta] Sculta is still not installed after setup. Read the messages above." >&2
exit 1

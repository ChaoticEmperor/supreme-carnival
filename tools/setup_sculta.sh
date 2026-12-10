#!/usr/bin/env bash
# Installs Sculta, the 3D modelling tool this project uses to build its models.
#
# What it does, in this order:
#   1. If Sculta is already installed inside this repository (either build below),
#      it does nothing.
#   2. If Rust (the "cargo" command) is installed, it builds Sculta from source.
#      That takes about 2 minutes, once.
#   3. If Rust is missing or the build fails, it downloads the ready-made
#      WebAssembly build with npm instead. That needs only Node.js 18 or newer
#      and takes a few seconds. In our tests both builds made identical model files.
#
# Everything goes into the ignored folder .tools/ inside this repository.
# This script never changes PATH, shell profiles or anything outside the repository.
# (Rust and npm keep their usual download caches in your home folder.)
#
# To skip Rust and use the npm build on purpose:
#   SCULTA_USE_NPM=1 tools/setup_sculta.sh
set -u
exec 1>&2   # every message goes to the error stream, so it can never mix into a program's output

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The exact Sculta this project is locked to. Change these three lines together, then
# delete the folder .tools so that the new version gets installed.
SCULTA_SOURCE="wrong-nebula/sculta"                        # on github.com
SCULTA_COMMIT="739a894047181249f900253cc953dec98a517fd4"
SCULTA_VERSION="sculta 0.4.6"                              # what "sculta --version" prints

NATIVE_DIR="$REPO/.tools/sculta"        # the Rust build:  bin/sculta and bin/sculta-mcp
NPM_DIR="$REPO/.tools/sculta-npm"       # the npm build:   node_modules/sculta-3d/
NPM_CLI="$NPM_DIR/node_modules/sculta-3d/bin/sculta.mjs"

say() { echo "[setup_sculta] $*"; }

# True when the given Sculta command runs, is the locked version, and can do what the
# asset pipeline needs. The second test matters: the package called "sculta-3d" on the
# public npm registry also prints 0.4.6 but is an older build without vertex colours.
works() {
  [ "$("$@" --version 2>/dev/null)" = "$SCULTA_VERSION" ] || return 1
  printf 'flat()\npivot("base")\ncheck = box(1, 1, 1) | vcolor(color=(1, 0, 0))\n' \
    | "$@" eval --strict - >/dev/null 2>&1
}

native_works() {
  local cli="$NATIVE_DIR/bin/sculta" mcp="$NATIVE_DIR/bin/sculta-mcp"
  if [ -x "$cli.exe" ]; then cli="$cli.exe"; mcp="$mcp.exe"; fi   # Windows
  [ -x "$cli" ] && [ -x "$mcp" ] && works "$cli"
}

npm_works() {
  [ -f "$NPM_CLI" ] && command -v node >/dev/null 2>&1 && works node "$NPM_CLI"
}

# ---- 1. Already installed? ----------------------------------------------------------
if [ "${SCULTA_USE_NPM:-0}" = "1" ]; then
  rust_note="skipped, because SCULTA_USE_NPM=1 is set"
  if npm_works; then say "Sculta (npm build) is already installed. Nothing to do."; exit 0; fi
else
  if native_works; then say "Sculta (native build) is already installed. Nothing to do."; exit 0; fi
  if npm_works; then
    say "Sculta (npm build) is already installed. Nothing to do."
    say "To try the Rust build again, delete the folder .tools/sculta-npm and run this script again."
    exit 0
  fi

  # ---- 2. Build from source with Rust ---------------------------------------------
  if command -v cargo >/dev/null 2>&1; then
    say "Building Sculta from source with Rust. This takes about 2 minutes..."
    if CARGO_NET_GIT_FETCH_WITH_CLI=true cargo install --locked --force \
         --git "https://github.com/$SCULTA_SOURCE" --rev "$SCULTA_COMMIT" \
         sculta-cli sculta-mcp --root "$NATIVE_DIR" </dev/null \
       && native_works; then
      say "Done. Sculta (native build) is installed in .tools/sculta/bin/."
      exit 0
    fi
    rust_note="installed, but the build failed (see the messages above)"
    say "The Rust build did not work. Falling back to the npm download."
  else
    rust_note="not installed"
    say "Rust (cargo) is not installed. Falling back to the npm download."
  fi
fi

# ---- 3. Download the WebAssembly build with npm --------------------------------------
give_up() {
  say "Sculta could not be installed."
  say "  Rust (cargo): $rust_note"
  say "  Node.js:      $1"
  say "Install Rust from https://rustup.rs or Node.js 18 or newer from https://nodejs.org,"
  say "then run tools/setup_sculta.sh again."
  exit 1
}

if ! command -v node >/dev/null 2>&1 || ! command -v npm >/dev/null 2>&1; then
  give_up "not installed (the commands \"node\" and \"npm\" were not found)"
fi
if [ "$(node -p 'Number(process.versions.node.split(".")[0]) >= 18')" != "true" ]; then
  give_up "version $(node --version) is too old, version 18 or newer is needed"
fi

say "Downloading the WebAssembly build of Sculta with npm..."
mkdir -p "$NPM_DIR"
# "github:...#commit" fetches exactly the locked commit, which ships a ready WebAssembly build.
# Do not replace it with "sculta-3d" from the npm registry: that one is the older build.
if (cd "$NPM_DIR" && npm install --prefix . --no-save --no-audit --no-fund \
      "github:$SCULTA_SOURCE#$SCULTA_COMMIT" </dev/null) && npm_works; then
  say "Done. Sculta (npm build) is installed in .tools/sculta-npm/."
  exit 0
fi
give_up "installed, but the npm download failed or the downloaded Sculta did not run (see above)"

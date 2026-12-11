#!/usr/bin/env bash
# Installs Sculta, the 3D modelling tool this project uses to build its models.
#
# What it does, in this order:
#   1. If Sculta is already installed inside this repository (either build below)
#      and comes from the locked commit, it does nothing.
#   2. If Rust (the "cargo" command) is installed, it builds Sculta from source.
#      That takes about 2 minutes, once.
#   3. If Rust is missing or the build fails, it downloads the ready-made
#      WebAssembly build with npm instead. That needs only Node.js 18 or newer
#      and takes a few seconds. The two builds make the same models; the files
#      can differ in the last digits of a few numbers.
#
# Everything goes into the ignored folder .tools/ inside this repository.
# This script never changes PATH, shell profiles or anything outside the repository.
# (Rust and npm keep their usual download caches in your home folder.)
#
# To skip Rust and use the npm build on purpose:
#   SCULTA_USE_NPM=1 tools/setup_sculta.sh

set -u
exec 1>&2   # every message goes to the error stream, so it can never mix into a program's output

case "${1:-}" in
  '') ;;
  -h|--help|help) sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "This script takes no arguments. Run it with --help to read what it does."; exit 2 ;;
esac

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The exact Sculta this project is locked to. Change these three lines together.
# Each install remembers the commit it was made from (the file installed_commit.txt in
# its folder), so after a change here the next run installs the new one by itself.
# tools/sculta.sh reads the SCULTA_COMMIT line below; keep it in this exact form.
SCULTA_SOURCE="wrong-nebula/sculta"                        # on github.com
SCULTA_COMMIT="739a894047181249f900253cc953dec98a517fd4"
SCULTA_VERSION="sculta 0.4.6"                              # what "sculta --version" prints

NATIVE_DIR="$REPO/.tools/sculta"        # the Rust build:  bin/sculta and bin/sculta-mcp
NPM_DIR="$REPO/.tools/sculta-npm"       # the npm build:   node_modules/sculta-3d/
NPM_CLI="$NPM_DIR/node_modules/sculta-3d/bin/sculta.mjs"
STAMP="installed_commit.txt"            # in each folder: the commit that install came from

say() { echo "[setup_sculta] $*"; }

# True when the given Sculta command runs, is the locked version, and can do what the
# asset pipeline needs. The second test matters: the package called "sculta-3d" on the
# public npm registry also prints 0.4.6 but is an older build without vertex colours.
works() {
  [ "$("$@" --version 2>/dev/null)" = "$SCULTA_VERSION" ] || return 1
  printf 'flat()\npivot("base")\ncheck = box(1, 1, 1) | vcolor(color=(1, 0, 0))\n' \
    | "$@" eval --strict - >/dev/null 2>&1
}

# from_locked_commit <install folder> <file the installer wrote>
# True when that install was made from SCULTA_COMMIT. An install from before the stamp
# file existed is recognised by the commit that Cargo or npm wrote into its own file.
from_locked_commit() {
  if [ -f "$1/$STAMP" ]; then
    [ "$(tr -d '[:space:]' < "$1/$STAMP")" = "$SCULTA_COMMIT" ]
  else
    grep -q "$SCULTA_COMMIT" "$2" 2>/dev/null
  fi
}

# Both tests below write the stamp file when the install passes and remove it when it
# does not. tools/sculta.sh only starts an install whose stamp names the locked commit.
native_works() {
  local cli="$NATIVE_DIR/bin/sculta" mcp="$NATIVE_DIR/bin/sculta-mcp"
  if [ -x "$cli.exe" ]; then cli="$cli.exe"; mcp="$mcp.exe"; fi   # Windows
  if [ -x "$cli" ] && [ -x "$mcp" ] && from_locked_commit "$NATIVE_DIR" "$NATIVE_DIR/.crates.toml" \
       && works "$cli"; then
    printf '%s\n' "$SCULTA_COMMIT" > "$NATIVE_DIR/$STAMP"
    return 0
  fi
  rm -f "$NATIVE_DIR/$STAMP"
  return 1
}

npm_works() {
  if [ -f "$NPM_CLI" ] && command -v node >/dev/null 2>&1 \
       && from_locked_commit "$NPM_DIR" "$NPM_DIR/node_modules/.package-lock.json" \
       && works node "$NPM_CLI"; then
    printf '%s\n' "$SCULTA_COMMIT" > "$NPM_DIR/$STAMP"
    return 0
  fi
  rm -f "$NPM_DIR/$STAMP"
  return 1
}

# Says so when a folder holds an install that is not the locked one.
note_old_install() {
  if [ -e "$1/bin" ] || [ -e "$1/node_modules" ]; then
    say "The Sculta in ${1#"$REPO"/} is not the locked version (or does not run). Installing it again."
  fi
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
  note_old_install "$NATIVE_DIR"

  # ---- 2. Build from source with Rust ---------------------------------------------
  if command -v cargo >/dev/null 2>&1; then
    say "Building Sculta from source with Rust. This takes about 2 minutes..."
    # Cargo's working files go into .tools/sculta-build, which is deleted afterwards.
    build_dir="$REPO/.tools/sculta-build"
    cargo_ok=0
    CARGO_NET_GIT_FETCH_WITH_CLI=true CARGO_TARGET_DIR="$build_dir" cargo install --locked --force \
         --git "https://github.com/$SCULTA_SOURCE" --rev "$SCULTA_COMMIT" \
         sculta-cli sculta-mcp --root "$NATIVE_DIR" </dev/null || cargo_ok=1
    rm -rf "$build_dir"
    say "You can ignore Cargo's warnings above about PATH and --locked. Nothing needs to be added to the PATH."
    # Cargo has just written the locked commit into .crates.toml, so drop any older stamp.
    if [ "$cargo_ok" -eq 0 ] && { rm -f "$NATIVE_DIR/$STAMP"; native_works; }; then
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

note_old_install "$NPM_DIR"
say "Downloading the WebAssembly build of Sculta with npm..."
mkdir -p "$NPM_DIR"
# "github:...#commit" fetches exactly the locked commit, which ships a ready WebAssembly build.
# Do not replace it with "sculta-3d" from the npm registry: that one is the older build.
if (cd "$NPM_DIR" && npm install --prefix . --no-save --no-audit --no-fund \
      "github:$SCULTA_SOURCE#$SCULTA_COMMIT" </dev/null) \
   && { rm -f "$NPM_DIR/$STAMP"; npm_works; }; then
  say "Done. Sculta (npm build) is installed in .tools/sculta-npm/."
  exit 0
fi
give_up "installed, but the npm download failed or the downloaded Sculta did not run (see above)"

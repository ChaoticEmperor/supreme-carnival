#!/usr/bin/env bash
# Builds every 3D model of the game from its Sculta script. Run it with no arguments:
#
#   tools/build_assets.sh
#
# What it does:
#   1. Makes sure Sculta is installed (tools/setup_sculta.sh).
#   2. Self-test: builds a 1 metre cube into build/asset_selftest/ and checks the result.
#      If this fails, the tool chain is broken and nothing else is built.
#   3. Builds every generator art_src/<name>.sculta into
#        art_out/<name>.glb                  the model
#        art_out/<name>.png                  a preview picture with 4 views
#        build/asset_reports/<name>.json     Sculta's report (triangles, size, watertight...)
#      The shared files art_src/lib/*.sculta are put in front of every generator.
#
# Sculta always runs in strict mode: a shape that is not a closed solid is refused.
# The script ends with exit code 0 only when everything worked.
set -u
shopt -s nullglob          # a pattern like art_src/*.sculta that matches nothing gives an empty list
export LC_ALL=C            # same file order on every machine

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1    # work from the top folder of the repository

SELFTEST_DIR="build/asset_selftest"
REPORT_DIR="build/asset_reports"
WORK_DIR="build/asset_work"     # each generator joined with the shared library, as Sculta sees it

stop() { echo "BUILD FAILED: $*" >&2; exit 1; }

# build_model <script> <name> <model folder> <report folder>
# Runs Sculta on one script. Writes <name>.glb and <name>.png into the model folder and
# <name>.json into the report folder. Returns non-zero, with a message, if anything is wrong.
build_model() {
  local script="$1" name="$2" out="$3" report="$4/$2.json"
  bash tools/sculta.sh eval --strict --scene --json \
      --out "$out/$name.glb" --render "$out/$name.png" --view quad \
      "$script" > "$report"
  sculta_exit=$?
  if [ "$sculta_exit" -eq 0 ] && grep -q '"ok":true' "$report" \
       && [ -s "$out/$name.glb" ] && [ -s "$out/$name.png" ]; then
    return 0
  fi
  case "$sculta_exit" in
    0) echo "  FAILED $name: Sculta reported success but an output file is missing or empty." >&2 ;;
    1) echo "  FAILED $name: the script has a mistake, or a file could not be written." >&2 ;;
    3) echo "  FAILED $name: the shape is not a closed solid (strict check)." >&2 ;;
    *) echo "  FAILED $name: Sculta stopped with exit code $sculta_exit." >&2 ;;
  esac
  if grep -q '"error"' "$report"; then
    # Show Sculta's own message: the text stored under "error" in the report.
    sed -e 's/,*"ok":false,*//' -e 's/^{"error":"//' -e 's/"}$//' -e 's/\\"/"/g' \
        -e 's/^/         Sculta says: /' "$report" >&2
    echo "         (line numbers count from the top of $script)" >&2
  fi
  return 1
}

# list_is <report> <key> <numbers>   e.g.  list_is report.json size 1,1,1
# True when the list of numbers stored under "key" in the report equals the given numbers.
# (Sculta writes 1.0 in the native build and 1 in the npm build; both count as 1.)
list_is() {
  sed -n 's/.*"'"$2"'":\[\([^]]*\)\].*/\1/p' "$1" | awk -F, -v want="$3" '
    { n = split(want, w, ","); same = (NF == n)
      for (i = 1; i <= n; i++) if (($i - w[i]) ^ 2 > 0.000000000001) same = 0
      found = 1 }
    END { exit !(found && same) }'
}

# expect "<what is checked>" <command...>   prints ok or FAIL and remembers any failure.
expect() {
  local what="$1"; shift
  if "$@"; then echo "  ok    $what"; else echo "  FAIL  $what" >&2; selftest_failed=1; fi
}

# ---- 1. Sculta installed? -------------------------------------------------------------
bash tools/setup_sculta.sh || stop "Sculta is not installed. Read the messages above."
echo "Using $(bash tools/sculta.sh --version)"

# ---- 2. Self-test: build a cube and check it ------------------------------------------
echo "Self-test: building a 1 metre cube into $SELFTEST_DIR/"
cube="art_src/selftest/pipeline_check.sculta"
[ -f "$cube" ] || stop "$cube is missing."
rm -rf "$SELFTEST_DIR"
mkdir -p "$SELFTEST_DIR" || stop "cannot create $SELFTEST_DIR"

build_model "$cube" pipeline_check "$SELFTEST_DIR" "$SELFTEST_DIR" \
  || stop "the self-test cube did not build."
build_model "$cube" pipeline_check_again "$SELFTEST_DIR" "$SELFTEST_DIR" \
  || stop "the self-test cube did not build the second time."

report="$SELFTEST_DIR/pipeline_check.json"
selftest_failed=0
expect "Sculta (strict mode) finished with exit code 0"  test "$sculta_exit" -eq 0
expect "model file (.glb) is not empty"            test -s "$SELFTEST_DIR/pipeline_check.glb"
expect "preview picture (.png) is not empty"       test -s "$SELFTEST_DIR/pipeline_check.png"
expect "report says ok"                            grep -q '"ok":true' "$report"
expect "shape is a closed solid (watertight)"      grep -q '"watertight":true' "$report"
expect "12 triangles"                              grep -q '"tris":12,' "$report"
expect "size is 1 x 1 x 1 metres"                  list_is "$report" size 1,1,1
expect "cube stands on the ground, centred"        list_is "$report" bbox_min -0.5,-0.5,0
expect "vertex colours are in the model file"      grep -q 'COLOR_0' "$SELFTEST_DIR/pipeline_check.glb"
expect "building twice gives the identical file"   cmp -s "$SELFTEST_DIR/pipeline_check.glb" \
                                                          "$SELFTEST_DIR/pipeline_check_again.glb"
[ "$selftest_failed" -eq 0 ] || stop "the self-test found a problem (see the FAIL lines above)."
echo "Self-test passed."

# ---- 3. Build every generator ---------------------------------------------------------
rm -rf "$REPORT_DIR" "$WORK_DIR"     # start clean, so no report of a deleted generator stays behind
mkdir -p art_out "$REPORT_DIR" "$WORK_DIR" || stop "cannot create the output folders"
built=0
failed=0
for generator in art_src/*.sculta; do
  name="$(basename "$generator" .sculta)"
  # Join the shared library files and the generator into one script for Sculta.
  for part in art_src/lib/*.sculta "$generator"; do cat "$part"; echo; done > "$WORK_DIR/$name.sculta"
  if build_model "$WORK_DIR/$name.sculta" "$name" art_out "$REPORT_DIR"; then
    echo "  built $name"
    built=$((built + 1))
  else
    failed=$((failed + 1))
  fi
done

if [ "$failed" -gt 0 ]; then
  stop "$failed generator(s) failed, $built built. Fix the errors above and run this again."
fi
if [ "$built" -eq 0 ]; then
  echo "No generators in art_src/ yet (files like art_src/prop_crate_a.sculta), so there is nothing to build."
else
  echo "Built $built model(s) into art_out/."
fi
echo "Asset build finished without errors."

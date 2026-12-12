#!/usr/bin/env bash
# Builds the 3D models of the game from their Sculta scripts.
#
#   tools/build_assets.sh                 builds every model
#   tools/build_assets.sh prop_crate_a    builds only art_src/prop_crate_a.sculta
#   tools/build_assets.sh --help          prints this explanation
#
# What it does:
#   1. Makes sure Sculta is installed (tools/setup_sculta.sh).
#   2. Self-test: builds a 1 metre cube into build/asset_selftest/ and checks the result.
#      If this fails, the tool chain is broken and nothing else is built.
#   3. Builds every generator art_src/<name>.sculta (or only the one you named) into
#        art_out/<name>.glb                  the model
#        art_out/<name>.png                  a preview picture with 4 views
#        build/asset_reports/<name>.json     Sculta's report (triangles, size, watertight...)
#      The shared files art_src/lib/*.sculta are put in front of every generator.
#      build/asset_work/<name>.sculta holds the joined script, exactly as Sculta saw it.
#      The picture leaves out collision and navigation parts, so they do not hide the
#      model; art_out/view/<name>.glb is the same model without them, for the catalogue.
#   4. Notes any model in art_out/ whose generator no longer exists.
#   5. Runs the validator (tools/validate_asset.sh) on what was built. A model that
#      fails is not done.
#   6. Copies the models into game/assets/models/ and the pose tables into
#      game/assets/anim/ for Godot, draws a contact sheet for every animation clip
#      (art_out/<character>_anim_<clip>.png; needs xvfb-run), and writes the
#      catalogue page art_out/index.html (tools/build_catalogue.sh).
#
# Sculta always runs in strict mode: a shape that is not a closed solid is refused.
# The script ends with exit code 0 only when everything worked.
# Only one asset build can run at a time in one copy of the repository.

set -u
shopt -s nullglob          # a pattern like art_src/*.sculta that matches nothing gives an empty list
export LC_ALL=C            # same file order on every machine

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1    # work from the top folder of the repository

SELFTEST_DIR="build/asset_selftest"
REPORT_DIR="build/asset_reports"
WORK_DIR="build/asset_work"     # each generator joined with the shared library, as Sculta sees it

stop() { echo "BUILD FAILED: $*" >&2; exit 1; }

# ---- Which generator? (nothing = all of them) -----------------------------------------
ONLY=""
case "${1:-}" in
  '') ;;
  -h|--help|help) sed -n '2,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
  -*) echo "Unknown option: $1. Run tools/build_assets.sh --help to read what this script does." >&2; exit 2 ;;
  *)
    [ "$#" -eq 1 ] || { echo "Give one generator name, or none to build everything." >&2; exit 2; }
    ONLY="$(basename "$1" .sculta)"      # accepts prop_crate_a, prop_crate_a.sculta or art_src/prop_crate_a.sculta
    if [ ! -f "art_src/$ONLY.sculta" ]; then
      echo "There is no generator art_src/$ONLY.sculta." >&2
      echo "Generators in art_src/:" >&2
      found_any=0
      for generator in art_src/*.sculta; do echo "  $(basename "$generator" .sculta)" >&2; found_any=1; done
      [ "$found_any" -eq 1 ] || echo "  (none yet)" >&2
      exit 2
    fi
    ;;
esac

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

# ---- One build at a time ---------------------------------------------------------------
# Two builds in one folder would delete each other's working files.
LOCK_DIR="build/asset_build.lock"
mkdir -p build || stop "cannot create the folder build"
mkdir "$LOCK_DIR" 2>/dev/null || stop "another asset build seems to be running in this folder. Wait for it to finish." \
  "If none is running, delete the folder $LOCK_DIR and try again."
trap 'rmdir "$LOCK_DIR" 2>/dev/null' EXIT
trap 'exit 130' INT TERM

# ---- 1. Sculta installed? -------------------------------------------------------------
bash tools/setup_sculta.sh || stop "Sculta is not installed. Read the messages above."
bash tools/build_palette.sh || stop "the palette files could not be written."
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

# ---- 3. Build the generators -----------------------------------------------------------
if [ -n "$ONLY" ]; then
  generators=("art_src/$ONLY.sculta")
  rm -f "$REPORT_DIR/$ONLY.json" "$WORK_DIR/$ONLY.sculta"
else
  generators=(art_src/*.sculta)
  rm -rf "$REPORT_DIR" "$WORK_DIR"   # start clean, so no report of a deleted generator stays behind
fi
mkdir -p art_out/view "$REPORT_DIR" "$WORK_DIR" || stop "cannot create the output folders"
built=0
failed=0
built_names=()
for generator in ${generators[@]+"${generators[@]}"}; do
  name="$(basename "$generator" .sculta)"
  # Join the shared library files and the generator into one script for Sculta.
  for part in art_src/lib/*.sculta "$generator"; do cat "$part"; echo; done > "$WORK_DIR/$name.sculta"
  if build_model "$WORK_DIR/$name.sculta" "$name" art_out "$REPORT_DIR"; then
    # The picture again, without the parts that are only for collision or navigation.
    helpers="$(sed -n 's/^\('"$name"'_\(colonly\|navmesh\)\)[[:space:]]*=.*/del("\1")/p' "$WORK_DIR/$name.sculta")"
    if [ -n "$helpers" ]; then
      { cat "$WORK_DIR/$name.sculta"; printf '%s\n' "$helpers"; } > "$WORK_DIR/$name.view.sculta"
      bash tools/sculta.sh eval --strict --scene --out "art_out/view/$name.glb" \
          --render "art_out/$name.png" --view quad "$WORK_DIR/$name.view.sculta" > /dev/null \
        || echo "  NOTE  could not draw $name without its collision part; the picture shows every part." >&2
    else
      cp "art_out/$name.glb" "art_out/view/$name.glb"
    fi
    echo "  built $name"
    built=$((built + 1))
    built_names+=("$name")
  else
    failed=$((failed + 1))
  fi
done

# ---- 4. Models whose generator is gone -------------------------------------------------
for model in art_out/*.glb; do
  name="$(basename "$model" .glb)"
  [ -f "art_src/$name.sculta" ] \
    || echo "  NOTE  art_out/$name.glb has no generator art_src/$name.sculta any more. Delete it and its .png if the model is gone."
done

if [ "$failed" -gt 0 ]; then
  stop "$failed generator(s) failed, $built built. Fix the errors above and run this again."
fi
# ---- 5. Validator ------------------------------------------------------------------------
if [ "$built" -gt 0 ]; then
  bash tools/validate_asset.sh "${built_names[@]}" || stop "the validator found problems (see above)."
fi

# ---- 6. Into the game, and the catalogue -------------------------------------------------
mkdir -p game/assets/models || stop "cannot create game/assets/models"
for name in ${built_names[@]+"${built_names[@]}"}; do
  case "$name" in
    ref_*) ;;                                   # reference sheets are not game models
    *) cmp -s "art_out/$name.glb" "game/assets/models/$name.glb" \
         || cp "art_out/$name.glb" "game/assets/models/$name.glb" || stop "cannot copy $name into the game" ;;
  esac
done
# Pose tables for the animations.
mkdir -p game/assets/anim || stop "cannot create game/assets/anim"
for table in art_src/anim/*.json; do
  cmp -s "$table" "game/assets/anim/$(basename "$table")" || cp "$table" game/assets/anim/ || stop "cannot copy $table into the game"
done
# Contact sheets: every clip of a character as a strip of pictures. A clip file is named
# <character>_<clip>.json, where the character model is chr_<character>_base.
if command -v xvfb-run >/dev/null 2>&1 && . tools/godot_env.sh 2>/dev/null; then
  "$GODOT" --headless --path game --import > /dev/null 2>&1
  # Four views of every game model, drawn by the game's engine (what the catalogue shows).
  for name in ${built_names[@]+"${built_names[@]}"}; do
    [ -f "game/assets/models/$name.glb" ] || continue
    xvfb-run -a -s "-screen 0 1024x1024x24" "$GODOT" --path game --rendering-driver opengl3 \
        --resolution 1024x1024 -s "$PWD/tools/render_views.gd" -- \
        "res://assets/models/$name.glb" "$PWD/art_out/${name}_views.png" \
        2>&1 | grep -q "views .*: OK" || echo "  NOTE  the game-engine views of $name could not be drawn." >&2
    xvfb-run -a -s "-screen 0 768x384x24" "$GODOT" --path game --rendering-driver opengl3 \
        --resolution 768x384 -s "$PWD/tools/render_views.gd" -- \
        "res://assets/models/$name.glb" "$PWD/art_out/${name}_silhouette.png" silhouette \
        2>&1 | grep -q "views .*: OK" || echo "  NOTE  the silhouette of $name could not be drawn." >&2
  done
  # Trials of the look: current models (upper row) beside trial ones (lower row).
  compare() {   # compare <out.png> <metres high> <spacing> <models> -- <models>
    xvfb-run -a -s "-screen 0 1600x1000x24" "$GODOT" --path game --rendering-driver opengl3 \
        --resolution 1600x1000 -s "$PWD/tools/render_compare.gd" -- "$PWD/art_out/$1" "${@:2}" \
        2>&1 | grep "comparison" || echo "  NOTE  the comparison $1 could not be drawn." >&2
  }
  # The running trial: current models (upper row) beside stylized ones (lower row).
  if [ -f game/assets/models/bld_house_small_s.glb ] && [ -f game/assets/models/env_tree_pine_s.glb ]; then
    compare compare_look_wide.png 19 10.5 env_tree_pine_b bld_house_small_b -- env_tree_pine_s bld_house_small_s
  fi
  # The style target scene (docs/STYLE_BIBLE.md), from the game camera and from further back.
  if [ -f game/scenes/style_target.tscn ]; then
    for view in 1.0 1.7; do
      xvfb-run -a -s "-screen 0 1830x824x24" "$GODOT" --path game --rendering-driver opengl3 \
          --resolution 1830x824 -s "$PWD/tools/render_scene.gd" -- res://scenes/style_target.tscn \
          "$PWD/art_out/style_target_$view.png" "view_distance=$view" 2>&1 | grep "scene picture" \
          || echo "  NOTE  the style target could not be drawn." >&2
    done
  fi
  # The island study (docs/STYLE_BIBLE.md), square, as its reference picture is: first as
  # the browser draws it, then with the PC-only effects (needs a Vulkan driver; the
  # software one, lavapipe, is enough: apt-get install mesa-vulkan-drivers).
  if [ -f game/scenes/island_study.tscn ]; then
    xvfb-run -a -s "-screen 0 900x900x24" "$GODOT" --path game --rendering-driver opengl3 \
        --resolution 900x900 -s "$PWD/tools/render_scene.gd" -- res://scenes/island_study.tscn \
        "$PWD/art_out/island_study.png" 2>&1 | grep "scene picture" \
        || echo "  NOTE  the island study could not be drawn." >&2
    lavapipe=/usr/share/vulkan/icd.d/lvp_icd.json
    if [ -f "$lavapipe" ]; then
      VK_ICD_FILENAMES="$lavapipe" xvfb-run -a -s "-screen 0 900x900x24" "$GODOT" --path game \
          --rendering-method forward_plus --rendering-driver vulkan --resolution 900x900 \
          -s "$PWD/tools/render_scene.gd" -- res://scenes/island_study.tscn \
          "$PWD/art_out/island_study_ultra.png" ultra=1 2>&1 | grep "scene picture" \
          || echo "  NOTE  the island study's PC picture could not be drawn." >&2
    else
      echo "  NOTE  no Vulkan driver here, so the island study's PC picture was not drawn." >&2
    fi
  fi
  # The line-up of modular characters put together from the part kit.
  if [ -f game/assets/models/chr_kit_base.glb ]; then
    xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path game --rendering-driver opengl3 \
        --resolution 1600x900 -s "$PWD/tools/render_lineup.gd" -- "$PWD/art_out/chr_kit_base_lineup.png" \
        2>&1 | grep "line-up" || echo "  NOTE  the line-up of modular characters could not be drawn." >&2
  fi
  for table in art_src/anim/*.json; do
    clip="$(basename "$table" .json)"
    model="chr_${clip%%_*}_base"
    [ -f "game/assets/models/$model.glb" ] || continue
    xvfb-run -a -s "-screen 0 1600x640x24" "$GODOT" --path game --rendering-driver opengl3 \
        --resolution 1600x640 -s "$PWD/tools/render_contact_sheet.gd" -- \
        "res://assets/models/$model.glb" "res://assets/anim/$clip.json" "$PWD/art_out/${model}_anim_${clip#*_}.png" \
        2>&1 | grep "contact sheet" || echo "  NOTE  the contact sheet for $clip could not be drawn." >&2
  done
else
  echo "  NOTE  no virtual screen (xvfb-run) or no Godot: animation contact sheets were not drawn."
fi
bash tools/build_catalogue.sh || stop "the catalogue page could not be written."

if [ -n "$ONLY" ]; then
  echo "Built art_out/$ONLY.glb and art_out/$ONLY.png (report: $REPORT_DIR/$ONLY.json)."
elif [ "$built" -eq 0 ]; then
  echo "No generators in art_src/ yet (files like art_src/prop_crate_a.sculta), so there is nothing to build."
else
  echo "Built $built model(s) into art_out/."
fi
echo "Asset build finished without errors."

# art_src/lib: shared pieces for every generator

This folder is for Sculta files that every generator needs: the colour palette and
small helper shapes (called macros). It is empty on purpose. The real library is a
Phase 2 task ("Asset pipeline proof").

How it works, once files exist here:

- `tools/build_assets.sh` puts every `lib/*.sculta` file, in alphabetical order, in
  front of each generator before Sculta reads it. A generator can therefore use
  anything defined here without asking for it.
- The plan names the two files `asset_lib.sculta` and `palette.sculta`. A macro is looked
  up when it is used, so the order matters only for a plain value that another top-level
  line uses: that value must come first.
- Only define things here; do not create models. Use numbers (`plank_t = 0.05`),
  colours (`wood = (0.55, 0.38, 0.22)`), macros (`def plank(w, d) = box(w, d, plank_t)`)
  and helper shapes whose names start with `_`. Any other named shape would be exported
  as part of every model.

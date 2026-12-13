# Island study: findings

What was learned from recreating one reference picture (a small tropical island seen from
a corner) as a real-time low-poly scene, between 12 and 13 December 2026 (builds 38 to 41).
The scene is `game/scenes/island_study.tscn`. It is a study of the look, not part of the
game. The reference pictures are in `docs/style_refs/` on the agent's machine only; they
are kept out of Git because they are not ours to publish.

## 1. How close it got

The render was laid over the reference at 600 x 600 pixels and the difference measured.

| Build | What was done | Average difference per colour channel | Pixels differing strongly |
| --- | --- | --- | --- |
| 38 | First pass: 19 models, layout by eye | 22.0 % | 34.0 % |
| 39 | Camera at 45 degrees, plank walls, stone rim, hanging fronds, soft light | 18.6 % | 24 % |
| 40 | PC effects, chiselled stones, porch, more props | 20.1 % | 32.9 % |
| 41 | Every model rebuilt beside its crop, layout from pixel positions, two critique rounds | 11.1 % | 15.7 % |

Build 40's figure is against the first reference, measured later with the same tool as
build 41. With the PC effects on, build 41 measures 10.9 % and 14.4 %.

It is not a match and was never going to be a perfect one: the reference is a painted
picture with bounced light and painted grain, and the project's models are untextured
with one flat colour per face.

## 2. What made the biggest difference

1. **Measure the reference before modelling.** The reference is 28 pixels per metre with
   a camera 45 degrees down and no perspective. Its main house is about 3.6 by 3 metres.
   Our first buildings were about 45 percent too big, and no amount of polish hid that.
2. **Judge each model beside its reference at the same angle and scale.**
   `tools/render_model_iso.gd` draws a model as the island camera sees it at a fixed
   number of pixels per metre, so it can lie next to a crop of the reference. This one
   tool did more than any change to the models.
3. **One model at a time, then a second pair of eyes.** Each group of models was rebuilt
   by one agent and corrected by an independent one that did not trust the first's report.
4. **Lay out from pixel positions, not by eye.** A ground point seen at pixel (sx, sy) is
   at x = ((sx - ox) / 19.8 + (sy - oy) / 14.0) / 2 and z = ((sy - oy) / 14.0 - (sx - ox) / 19.8) / 2,
   where (ox, oy) is where the world's origin is drawn.
5. **Critique by region.** Four quadrants and the whole picture, each listing concrete,
   measurable differences, followed by fixes.

What did not help: rescaling the whole island by a guessed factor (tried at 45 percent
and undone: buildings collided and plants landed in the lagoon), and the PC-only lighting
effects, which change the measured figure by 0.2 points.

## 3. Rules for models that came out of it

- **Plank walls without textures:** the wall is a dark core; one board per course lies on
  it, a few centimetres proud. Twelve triangles a course.
- **Tiled roofs:** rows that each lie a little flatter than the roof, so every row's edge
  stands proud of the one below; tiles in a few close tones, not two strong stripes.
- **Stone:** blocks of about a metre that narrow towards the top (a four-sided cone turned
  45 degrees), in two tones, tops a step lighter than sides. Never long slabs.
- **Palm fronds:** several flat segments end to end, each hanging lower, narrower and
  darker; bright on top, deep green beneath. Plain boxes of equal width read as a star.
- **Leaves:** wide in the middle, pointed at the tip, folded a little along the middle.
- **Stilts and frames:** add the slanting braces; they are what makes timber look built.
- **Leaning things:** the validator's `origin: foot` lets a palm's origin be where it
  stands and not the centre of its bounding box.
- **Colour:** sample colours from the reference and add them to the palette. Greys for
  rock must be warm, greens for palms darker than they first seem.

## 4. Rules for the scene

- **Soft pale shadows:** shadow strength about 0.6, blur about 3, a strong cool sky light
  against a moderate warm sun.
- **A bounce light:** a weak warm light from below, in the ground's colour, lifts
  undersides. It works on every renderer.
- **Sea:** one fan of triangles, pale behind the island and dark at the picture's edge,
  that takes no light; a thin band of shallow green against the stones.
- **Lagoon:** three flat tones, palest at the shore.
- **Density:** the reference has dozens of small objects. A hundred placed copies of 34
  kinds of model still looks sparser than it.

## 5. Sculta findings

- `sin`, `cos` and `atan2` work in radians, but `rot()` takes degrees. `asset_lib.sculta`
  now has `sind`, `cosd` and `atan2d`.
- A list comprehension pipes as the union of its items. Overlapping items cost extra
  triangles; items that do not touch stay loose pieces; an empty list fails.
- The bare `<model>_mesh` part must be one connected piece. Parts allowed to be loose
  must be named `<model>_mesh_<piece>` and listed under `loose_parts` in the spec.
- A model's bounding box must be centred on its origin unless the spec says
  `origin: foot`, `corner` or `grip`. Steps, porches and awnings push a house off centre,
  so they are better as their own models.
- `cone(r0, r1, h, segs=n)` and `cyl` keep triangle counts low; `loft` does not.
- Concurrent builds must be serialised: `flock <lockfile> tools/build_assets.sh <name>`.

## 6. Renderer findings

- **Three renderers, three pictures.** The browser (Compatibility) draws the same light
  values brighter than the phone's (Mobile) and the PC's (Forward+) do. A bare grey floor
  under the same sun read 0.96 in the browser's renderer and 0.77 in the other two. The
  web page is therefore not a true preview of the installed game.
- **The phone's renderer may lose the sun.** On the agent's machine, with a software
  Vulkan driver (lavapipe), the Mobile renderer drew every scene as if in shadow whenever
  the sun cast shadows: about a third as bright. With shadows off, or with Forward+, the
  sun was there. Whether a real phone does this is not known. See `docs/RISKS.md`, risk 3.
  Only an installed APK can settle it.
- **A software Vulkan driver is enough to draw the PC and phone pictures here:**
  `apt-get install mesa-vulkan-drivers`, then
  `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`. Without it Godot falls back to
  the browser's renderer without saying so loudly.
- **PC-only effects** (`style_ultra.gd`: shading in crevices, light bounced between
  surfaces, glow, distance-softened shadows) exist only in Forward+. They roughly double
  the draw calls and change the look only slightly on flat-coloured models.
- An orthographic camera 60 m from the scene with a 60 m shadow range sits at the edge of
  the range; the study now uses 40 m and a 120 m range.

## 7. Cost

Build 41, browser's renderer, 600 x 600: 77 draw calls; 34 kinds of model, 100 placed
copies, about 46,700 model triangles (about 95,000 drawn with the shadow pass). The three
buildings are 1,500 to 2,600 triangles each, the crag about 3,000, a palm about 1,100.
These are study budgets, well above what the game's village uses, and no phone frame
rate has been measured for the scene.

## 8. What still differs from the reference

- The crag is fewer, larger blocks with less foliage spilling over it.
- Rim stones are more uniform and paler; the reference has greyer, more varied stones.
- The lagoon is narrower on the left and lacks the soft bright halo into the sea.
- A dark straight-edged patch shows in the sea below the rim (a defect).
- No painted grain, little soft shading in crevices, no reflection of the island.
- Less small clutter, especially fruit and pots on the left beach.
- The water tower is simpler and smaller than the reference's lattice.
- The umbrella sits a little too far right.
- The reference is not a true 45 degree corner view everywhere: its gable walls run
  flatter than any consistent camera gives, so some outlines cannot coincide.

## 9. What was not done or not verified

- Nothing was tested on a phone, and the installed APK has never been confirmed.
- The style target and this study are not rolled out to the game; the owner's approval of
  the style target is still open.
- The triangle figure printed by the scene renderer was not broken down.
- A YouTube video the owner sent could not be read: only its title and channel came
  through, because YouTube refused automated access.
- The two comparison scripts used for the measurements (`look.py`, `scene.py`) are in the
  session's scratch folder, not in the repository.

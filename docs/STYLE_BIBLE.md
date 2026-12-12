# Style bible

The look the whole game is to have, as rules that can be checked. Written on 12 December
2026 from two reference pictures the owner supplied (`docs/style_refs/ref_diorama.jpg`, an
isometric coastal diorama, and `docs/style_refs/ref_lighthouse.jpg`, a Nordic coastal
village). The pictures are a guide to style only; no shape, layout or design in them is
copied. They are kept out of Git (see `docs/style_refs/README.md`).

The pipeline does not change: Sculta only, no textures, colours stored on the model, rigid
parts, batching, Godot's Mobile renderer on phones (Compatibility in the browser), and 60
frames per second on phones as the floor.

**Status: a target, not yet the game.** The rules below are shown in one standalone scene,
`game/scenes/style_target.tscn`. Nothing else has been changed. The owner approves the
scene's picture before the style is rolled out.

## 1. Proportions and geometry

| Rule | How it is built | Where |
| --- | --- | --- |
| Chunky diorama scale: trim is thicker than life | Roof 0.32 m thick, 0.65 m past the walls; white boards 0.14 m thick on every roof edge and 0.22 m up every corner; window frames 0.15 m wide with a sill that sticks out 0.26 m | `kit_cottage_roof`, `kit_fascia`, `kit_corner_boards`, `kit_chunky_frames` |
| A visible foundation and a step | A stone band 0.42 m high, proud of the walls, fading into the ground; a step at the door | `kit_stone_base`, `kit_chunky_door_frame` |
| A raised chimney | 0.75 m above the ridge, with a cap, near the ridge so it breaks the outline from the game camera | `kit_tall_chimney` |
| Cliffs and rocks are stacked angular blocks | Boxes of uneven size, turned and tipped a few degrees, a smaller row on a larger; never a smooth or rounded shape | `env_cliff` |
| Rock has a sunlit top and a dark side | Tops in `pal_cliff_top`, sides in `pal_cliff` darkening to the ground | `env_cliff`, `env_rock` |
| Pines are stepped cones in two or three greens | Six-sided skirts, deep green at the bottom to sunlit green at the top | `env_pine_skirt` with `pal_pine_deep`, `pal_pine_mid`, `pal_pine_sun` |
| Autumn bushes break up green and grey | Small faceted lumps in orange with a red side; a few, not many | `env_blob`, `env_bush_a` |
| Timber shows its planks | Planks 0.36 m wide with a 0.04 m gap, on beams and posts that stand above the deck | `prop_dock_a` |

## 2. Palette

`art_src/lib/palette.sculta` is the only place a colour is written. `tools/build_palette.sh`
writes `game/scripts/data/palette.gd` from it, so scripts use the same colours
(`Palette.GRASS_SUN`); a test fails if the two differ.

| Use | Colours |
| --- | --- |
| Walls | `pal_barn_red`, `pal_coast_blue`, `pal_sage`, `pal_wall_cream` |
| Roofs | `pal_roof_slate`, `pal_terracotta` |
| Trim | `pal_trim_white` on every edge that should read from far away |
| Brick and timber | `pal_brick`, `pal_timber_honey` (decks), `pal_timber_cedar` (posts and beams) |
| Ground | `pal_grass_sun`, `pal_sand_warm` |
| Rock | `pal_cliff` (sides), `pal_cliff_top` (tops) |
| Plants | `pal_pine_deep`, `pal_pine_mid`, `pal_pine_sun`; `pal_autumn_orange`, `pal_autumn_red` |
| Water | `pal_water_shallow`, `pal_water_deep`, `pal_foam` |

**Not done yet (waits for approval):** `VillageWorld` and `archetypes.json` still hold
colours of their own. Rolling the style out includes moving them to `Palette`.

## 3. Light, shade and air

| Rule | Value in the style target |
| --- | --- |
| A warm sun, fairly high, with crisp but soft-edged shadows | 50 degrees up, colour (1.0, 0.93, 0.80), energy 0.82 |
| A cool sky that fills every shadow, so shaded faces are slate-blue, never grey or black | Ambient (0.56, 0.68, 0.88), energy 0.34 |
| The sun and the sky together must not wash out the pale colours | Sun plus ambient stays near 1.15; no tone mapping curve, so colours on screen are the palette's |
| Things stand on the ground | `shade()` and `ground_fade()` on rocks, cliffs, trees, bushes, timber and foundations; never across a house's big flat walls |
| Water | A flat sheet; turquoise at the shore to deep blue 10 m out; a white foam band against the shore and a thin foam line that drifts out; scattered sun glints. No depth or screen texture is read (`assets/shaders/water.gdshader`, `water_plane.gd`) |
| Air | Depth fog in the sky's colour, density 0.0012: barely there at the game camera's distance |

On PC and macOS the same scene may add glow, a longer shadow distance and a higher
resolution scale; those are settings, not assets (decision 32).

## 4. What the references have that this pipeline cannot give

The two pictures are not renders of low-poly game scenes. They look like paintings made by
an image generator: light bounces between surfaces, every crevice is softly darkened, and
surfaces carry painted detail (roof tiles, plank grain, rock cracks, leaf clusters).
Counting what is drawn, the diorama alone would need several hundred thousand triangles and
textures to reproduce as shown. What carries over to an untextured phone game is the
choices: palette, trim contrast, warm light with cool shadows, proportions and density of
props. What does not carry over is bounced light, soft crevice shading everywhere, and
painted surface detail.

## 5. The island study

On 12 December 2026 the owner asked for one reference picture (a small tropical island seen
from a corner, kept on this machine as `docs/style_refs/ref_island.jpg`, not in Git) to be
recreated piece by piece. The result is `game/scenes/island_study.tscn`, opened with the
ISLAND STUDY debug button. It is a study of the look, not part of the game.

| What | How it is built |
| --- | --- |
| Big house on stilts, tiled roof | `bld_stilt_house_a`: roof rows in two terracotta tones, each row lying a little flatter than the roof so its edge stands proud |
| Brown hut on stilts | `bld_stilt_hut_a`: the same macros with plank colours |
| Two-storey lookout with a railed roof | `bld_hut_flat_a`, with `prop_awning_a` beside it |
| Water tower | `prop_water_tower_a` |
| Palms | `env_palm_a`, `env_palm_b`: height, bend, number of fronds and a seed |
| Tall rock and the island's rim | `env_crag_a`, `env_shore_a`, `env_shore_b`: length and seed, stones in two tones |
| Decking, dock, steps, ladder | `prop_deck_a`, `prop_dock_a`, `prop_steps_a`, `prop_ladder_a` |
| Small things | `prop_umbrella_a`, `prop_bench_a`, `prop_pergola_a`, `prop_buoy_a`, `prop_boat_a`, `prop_lifebuoy_a`, `prop_rail_a`, `prop_barrel_a`, `prop_pot_a`, `env_fern_a`, `env_bush_b`, `env_stone_a`, `prop_crate_a`, `env_grass_tuft_a` |

The shared shapes are in `art_src/lib/island.sculta`; the scene's light, flats and batches
come from `game/scripts/maps/style_stage.gd`, which the style target uses too.

What the second pass (build 39) added, each a rule worth keeping for the game:

- **Plank walls without textures:** the wall is a dark core; one board per course lies on it, 4 cm proud. 12 triangles a course.
- **Stone in two tones:** every second stone belongs to a darker part, tops are a step lighter than sides, and stones are about a metre, never slabs.
- **Fronds that hang:** three blades end to end, each lower, narrower and darker.
- **Pale soft shadows:** shadow strength 0.6, blur 3.0, sky light 0.62 against a sun of 0.75.
- **A sea that fades:** one fan of triangles, pale in the middle and dark at the rim, taking no light.

**Cost** (Compatibility renderer, 600 x 600): 63 draw calls, about 42,500 triangles, 72 objects.

**How close it is.** The render was laid over the reference at the same size. The average
difference per colour channel is 18.6 percent of the full range (22 after the first
pass), and 24 percent of pixels differ strongly (34 after the first pass). It is not a match and cannot become one with this pipeline: the layout,
the kinds of thing and the colour families agree; the reference's soft bounced light,
painted plank and stone detail, sea reflections and the sheer number of small objects do
not. What the study shows the pipeline still lacks is listed in the development log entry
for builds 38 and 39.

### The third pass (build 40)

- The target is now the flat-shaded low-poly version of the island (`ref_island_lowpoly.png`)
  and the three asset sheets, all kept out of Git.
- `ultra` in `style_stage.gd` turns on the PC-only effects (`style_ultra.gd`). The cost in
  the island study under Forward+: 140 draw calls, about 92,000 triangles drawn (shadow
  passes included), against 74 and about 46,600 in the browser's renderer.
- Difference from the low-poly reference: 17.0 percent (browser look), 16.0 percent (ultra).

### The rebuild (build 41)

- Every island model was rebuilt beside a crop of the reference at the reference's own
  scale (28 pixels per metre, camera 45 degrees down), using `tools/render_model_iso.gd`.
- Difference from the reference: 11.1 percent per colour channel (browser look), 10.9
  percent (PC effects); it was 20.1 percent before the rebuild.
- The lesson for the game's own assets: size and judge a model beside its reference at the
  same angle and scale, one model at a time, and have a second pair of eyes correct it.


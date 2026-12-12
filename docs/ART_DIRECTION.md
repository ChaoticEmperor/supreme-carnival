# Art direction

Written on 11 December 2026 from three reference pictures the owner sent, and the owner's
wish to take the camera angle and the general look of characters, world and environments
from the game Project Winter. The pictures are not stored in this repository: they belong to
other people, and the repository is public.

**How the references are used.** They set a direction: the camera angle, how simple the
shapes are, how light and colour are handled. Nothing is copied. Every character, building,
prop and map in this game is our own design, built from our own Sculta scripts (rules 14 and
16). No model, texture, character design, map or interface from Project Winter or from any
asset pack is reproduced.

## Camera

- High, angled top-down view, about 55 to 60 degrees down from the horizon.
- A narrow view angle from far away, so the picture is flat and almost map-like, with little
  perspective distortion.
- The character is small on screen, roughly a tenth of the screen height, so the player sees
  what is coming from every side.
- In the game now: `FollowCamera` with offset (0, 19, 12.5) and a 32 degree view angle. Both
  are exported numbers.

## Shapes

- Chunky low-poly: few, large, flat faces with hard edges. No smooth shading.
- Slightly exaggerated proportions: thick tree trunks, tall cone trees built from stacked
  tiers, roofs with a clear overhang, big simple rocks made of a few facets.
- Characters are small and simple: a readable silhouette (head, coat, backpack or tool)
  matters more than detail. No faces are needed at this camera distance.
- Small clutter makes a place feel lived in: fence posts, stumps, signposts, woodpiles,
  jetties, stones along a path.

## Colour and light

- Flat colours from one palette, no textures (this matches the plan: vertex colours).
- One strong hue per kind of thing, a little unreal: for example warm red-brown trees
  against cool ground. Muted overall, with a few saturated accents.
- A low sun with long, soft-edged shadows that fall across the ground and give the flat
  shapes their depth. The shadow colour is tinted (blue or purple), not black.
- Ground is a broad, gently shaded surface with only light marks: tracks, paths, patches.
- Weather and air: light falling particles (snow, ash, dust) and a soft haze at the edges.

## What this changes in the plan

- The palette task in group 2.1 starts from this note. The plan's "muted post-apocalyptic
  tones with blood red and warning yellow" still holds; the references add the tinted
  shadows and the one-strong-hue-per-thing idea.
- The owner's task "collect five to ten reference screenshots" in group 2.1 is partly done:
  three pictures were given. They stay with the owner.
- Shadow quality matters more than the plan assumed, because the look leans on long
  shadows. That costs frame time on a phone, so it is checked at gate 1 and gate 2.

## Characters: the standard the owner set on 11 December 2026

The owner showed two more pictures (a sheet of chunky faceted knights, and a folded-paper
figure) and asked for characters "to this standard". Taken from them, as style only; neither
design is copied:

- **Chunky proportions.** A big head, wide shoulders over a narrow waist, short thick legs,
  heavy forearms and boots. It reads from the high camera.
- **Facets, not boxes.** Every part tapers and has cut corners, and is shaded flat, so each
  facet catches the light differently.
- **Layered pieces in their own colours.** A cap, a belt with a pouch, a pack with a bedroll:
  separate parts that hang from a bone.
- **No face.** As in both pictures.

How it is built: `art_src/lib/character.sculta` lofts each part through a few eight-cornered
rings. The price is triangles: about 1,700 for a zombie and 2,300 for the player, where the
box figures had under 200.

## Folded paper, and the warm low sun (owner, 11 December 2026, second request)

The owner sent the folded-paper figure again with a screenshot of a snowy forest at sunset
and asked to "make our character and assets to look something like this". Style only.

- **Folded paper.** Parts come to a crease at the front and back (six-cornered rings, not
  eight). Clothes flare like paper cones: a coat's skirt, a short cape, a pointed cap. A pale
  band runs along each hem.
- **Trees** are tall, slender stacks of overlapping six-sided skirts in two rust reds, on a
  thin trunk (`env_tree_pine_a`). **Rocks** have a few large flat faces (`env_rock_a`).
- **Light.** A low, warm sun (16 to 34 degrees up) so everything throws a long shadow; a
  cooler, violet-grey ambient so the shadows are coloured, not black; pale warm ground so
  the shadows and the characters stand out.

## Characters: back to the box figures (owner, 11 December 2026, third decision)

After seeing builds 24 and 25 the owner chose the first, plain box character: "this looks
much better than current". **Characters are box figures**: straight boxes, one colour per
part, a pack on the back, no facets, no flared clothes. The two character sections above are
kept as a record of what was tried and are not the standard. The pine, the rock and the warm
low sun from build 25 stay until the owner says otherwise.

## Characters: modular townspeople (owner, 11 December 2026, fourth decision)

The owner chose the style of a reference picture of low-poly townspeople for characters:
slim, slightly tapered boxes; head and hands a little large; clothes in layers and strong
colour blocks; a hat or hair shape that tells the type at a glance; the face only a dark
brow. Built as the part kit `chr_kit_base` (decision 31, `docs/CHARACTERS.md`). The box
figures stay in the game until the owner has compared the two on the phone.

## Environment: the island picture (owner, 12 December 2026)

The owner sent a picture of a small low-poly island (a lighthouse, a red cabin, pines,
rocks, a jetty) as inspiration for the environment. Style only; nothing is copied. Taken
from it:

- **Ground in flat layers:** sand all round, a grass clearing on it, dirt paths on the grass.
  Muted, matte colours.
- **Green pines** in stacked six-sided skirts, two greens, in three sizes, with a few rust
  ones among them. Trees stand in clumps and close the map as a forest edge.
- **Small things that tell a story:** fences round yards, stacked firewood, a ring of stones
  with logs, grey rocks in two sizes, tufts of dry grass.
- **A red house with pale trim and a dark roof** (ours already is one). A porch, a chimney
  with smoke and a jetty are not built.

The low sun stays but is a little higher (22 to 44 degrees), so shadows are shorter than in
build 25. The rust-only forest and the pale pink ground of build 25 are gone.

## Baked shading (owner, 12 December 2026, after the trial and an outside review)

- **Shade and ground fade** go on things with small faces: pines (each skirt darker at its
  lower edge), rocks, the crate, the fence, the woodpile, the campfire. They cost no
  triangles.
- **Not on big flat walls.** A house's walls stay one flat colour, because a gradient across
  a few large triangles shows as bands; only the slab fades into the ground.
- **No bevels.** They cannot be seen from the game camera and more than doubled the crate's
  triangles.

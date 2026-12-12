# Research notes

What was read on the owner's request, and what the project takes from it. Ideas only: no
code, asset or design is copied from any of these sources.

## Unreal Engine 5.9 documentation (read on 11 December 2026)

The game is built in Godot, so nothing here can be used directly. Seven technique pages
were read for ideas that do not depend on the engine.

| Page | The idea | What we do with it |
| --- | --- | --- |
| MassEntity Overview | Keep many agents as plain data in tightly packed lists, and run stateless systems over the lists in batches, instead of one object with its own logic per agent | Already how `HordeManager` works (arrays of positions, velocities, health). It confirms the plan's choice |
| Animation Budget Allocator | Give animation a fixed time budget (1 ms by default there). When it is exceeded, rank characters by importance and let the less important ones update less often or stand still, with a limit on how many change state per frame so nothing flickers | Build 21: zombies out of view are redrawn only on every fourth physics step. If gate 2 fails, the next step is the same idea for zombies in view but far from the player |
| Significance Manager | One place that scores every object against the camera or player each frame; objects lower their own cost from the score. The page itself says the scoring alone saves nothing | Use the zombie's distance to the player as the score. No separate system is needed at this size |
| Performance Guidelines for Mobile | Budgets per view: at most 700 draw calls and 500,000 triangles (their figure for 30 frames per second on old tablets). Keep see-through materials small on screen, because drawing over the same pixel twice can double the cost. Lighting gets dearer in tiers, from unlit to one real-time sun | Our own budget is far lower (120 draw calls). The debug readout now shows draw calls, so the owner can read them on the phone. One real-time sun, no see-through materials on models |
| Rendering Optimization for Mobile | Draw calls are the main limit on phones (aim for under 500 on weaker devices). Merge meshes so each object has one material; colour by vertex colour instead of many materials; extra triangles are cheaper than normal maps | Already done: one palette material, vertex colours, every model merged into one mesh on import, the horde in eleven batches. Their numbers are for their engine, not tested figures for Godot |
| Frame Pacing for Mobile | Cap the frame rate below the screen's refresh rate so frame times stay even; even frames feel smoother than a higher but uneven rate | The plan's settings screen (group 4.1) has a 30 or 60 cap. If the phone cannot hold 60 with the horde, cap at 30 rather than letting it wander |
| Mesh Auto-Instancing on Mobile | Draw many copies of a mesh in one call by putting each copy's data in a buffer or texture. Their note: some Mali phone chips only allow small buffers | Godot's `MultiMesh` is this technique and the horde uses it. The Mali note is a reason to test on the real phone |

Not read: the pages on zone graphs, crowd avoidance, vertex-animation textures, level-of-detail
merging, state trees and the environment query system. The index did not link the first
three; they can be read later if the horde needs more.

## YouTube channel "Coding Quests" (11 December 2026)

A Godot channel about why games feel good or bad. The automatic subtitles of **seven videos
were read in full** (YouTube then refused this machine further downloads, so the others are
known by title only). Ideas only; no code or asset is taken.

| Video | What it says | What we do with it |
| --- | --- | --- |
| Why Your Camera Makes Movement Feel Bad | Shift the view a capped distance towards where the player aims or faces, so the next danger is seen before walking into it; keep enough view behind for retreating; do not zoom out until warnings are tiny; keep the view off empty space outside the level; change views before a fight, not during; snap on restart; tune smoothing last. | **Done (build 22):** the camera leads 1.8 m towards the facing direction, slowly, so a quick turn does not swing it. Level-edge limits wait for the village map (3.2). |
| Why Getting Hit in Your Game Feels Unfair | An attack is warning, strike, recovery. Only the strike hurts, once per swing. The area that hurts must match what is seen; the player's own hit area can be a little smaller, so grazes miss. | **Done (build 22):** a zombie now stops and raises its arms for 0.4 s; the blow lands only if the player is still within 1.7 m. Before, damage came first and the animation after. |
| How to Make Simple Enemies Fun to Fight | Once a warning starts it always ends in a swing, so it can miss. A new enemy is worth adding only if the player has to move or choose differently, not if it only has more health. A hit enemy stops steering for a moment (hit stun), so the push shows. Announce spawns; count each death once. | The committed wind-up is in. Runners already change how the player moves. For the two zombie variants (3.1): make them differ in what the player must do, not in numbers. Hit stun goes to 3.3. |
| Why Your Enemies Look So Stupid | Enemies need a route, not a direction; the route must leave room for the body's width; refresh the destination only when the target moved enough; reaching the end of a route is not being in attack range; crowds jam in doorways even when each route is right. | Our flow field already covers the first four (walls are widened by the body radius, rebuilt every 0.35 s, attack checks real distance). Doorways: test a horde through the house door when the village is built (3.2). |
| Why More Effects Can Make Your Game Feel Worse | Effects must not cover the next warning; line them up with the moment of contact; a very short freeze on contact; small reaction for small hits, large for heavy ones; test at the real attack rate, where shake and particles pile up; offer to turn shake down. | Rules for group 3.3. Our shake already cannot stack beyond the strongest hit. |
| Why Good Animations Can Still Look Wrong (the subtitles were those of the camera video) | Same as the camera row. | Nothing more. |
| Is Godot Why Your Game Looks Bad? | Start with the sun: low and from the side, warm, so walls differ in brightness and shadows are long. Then a sky that lights the shaded side in a cooler colour. Then tone mapping, contact shading, a little fog for depth, a small light on the player, lamps. Shadows were the most expensive part; lower shadow quality rather than remove the sun. Grass by the thousand as one `MultiMesh`, with no shadows and a distance limit. | For lighting (3.2, 3.3): warm low sun and cool sky light cost nothing and come first; the screen-space effects are not for the phone. |

Not read (refused by YouTube): Why Your Combat Feels Weak, Why Most Top-Down Movement Feels
Bad, Why Your Character Feels Like a Sliding PNG, Why Games Ignore Buttons You Definitely
Pressed, Why Button Mashing Works So Well, the lighting video, How Open World Games Fake
Forests, How Games Teach You Without a Tutorial. From the title of the fourth alone: an axe
press made while the last swing recovers is now remembered for 0.25 s (build 22).

## Report "Engineering AA-Quality Low-Poly 3D Assets with Claude Code, Sculta, and Procedural Pipelines" (owner's PDF, read 12 December 2026)

A 16-page research report the owner brought, read in full. It is written for PC and console
games with textures and several tools; much of it does not apply to a vertex-coloured phone
game built with Sculta alone. Its claims about Sculta's history and benchmarks were not
checked.

| What it says | Where we stand | What we do with it |
| --- | --- | --- |
| Silhouette first: an asset must be recognisable as a flat black shape at the game camera's distance | Judged by eye from previews and the game camera | Candidate: a black-silhouette picture per model in the catalogue |
| One facet size across the world | Tapered boxes, five- and six-sided cones; no smooth or dense meshes | Keep; write it into `docs/ART_DIRECTION.md` when the look is settled |
| Shading must be deliberate: all flat, or one-segment bevels with face-weighted normals | All flat | Candidate trial: bevel and `smooth(angle=35, weighted=true)` on the crate and a house, beside the flat ones |
| One palette, vertex colours, baked ambient occlusion | Palette and vertex colours yes; no baked occlusion | Candidate trial: Sculta's `vcolor(ao=...)`; the validator's palette check would have to allow the darkening |
| Lighting carries the look: angled key light, grounded shadows, distance fog | Low warm sun yes; no fog | Group 3.3 (final lighting): try depth fog on the Compatibility renderer |
| Budgets in triangles; background props 100 to 500 on mobile; levels of detail | Props 48 to 500; no levels of detail | Nothing now; found separately that `loft` inflates the character kit |
| Modular walls: pivot on a grid corner, thickness inward | The wall kit already does this | Nothing |
| Rocks by subdivide, displace, decimate; trees by space colonisation; buildings by shape grammars | Rocks and pines from cones; ten houses placed by hand | Not needed at this size |
| Foliage: leaf cards, spherical normals, wind in vertex colours | Solid cone trees, no textures | Wind sway in a vertex shader goes to the parking lot |
| Characters: image-to-3D, Blender clean-up, skinning | Rigid parts from the kit | Does not fit; rule 14 forbids other generators |
| Effects: purpose-built meshes with cut-out shaders instead of many see-through particles | No effects yet | Take into group 3.3: an arc mesh for the axe swing; avoid overdraw |
| Props look pasted on; on mobile, tint the base of each prop towards the ground with vertex colours | Not done | Candidate trial with `vcolor(low=, high=)` on houses, trees and rocks |
| Sizes without many model files: 27-slice scaling in a shader, or a few parametric variants | Parametric scripts with a few variants (two house lengths) | Keep; 27-slice is for textured, bevelled assets |
| Validate every asset automatically, then look at it at game scale | Own validator, game-engine views, game-camera review | Nothing; the Khronos validator would be one more tool to add |
| Short visual loops, one bounded fix per round | Three rounds per asset | Nothing |

One statement in it does not match what was measured here: that drawing many copies of a
very small mesh in one batch gains little. On the owner's phone the batched horde ran at 60
frames per second and the unbatched one at 36 to 45.

## Stylized low-poly references on ArtStation (looked at 12 December 2026, on the owner's request)

The owner asked for a more stylized look and for references from ArtStation, Pinterest or
Google Images. Thirty-two cover pictures from ArtStation's public search ("stylized low poly
house", "... tree rocks", "... village diorama", "... props flat shaded") were looked at.
Pinterest and image searches could not be read from this machine. No picture is kept in the
repository and no design is copied; these are the traits most of them share:

| Trait | What it means for our models |
| --- | --- |
| Exaggerated proportions | Roofs far too big for their walls, steep, thick, kicked out at the eaves; chimneys fat and leaning; nothing quite upright |
| Chunky secondary shapes | Heavy corner timbers and eave beams, thick window and door frames with sills, a step at the door |
| A base that grounds the building | A band of stone round the foot of the walls |
| Hot roof, pale walls | One saturated warm colour on the roof against cream or white walls; windows that glow |
| Trees as characters | Fat layered skirts, lighter towards the top, trunks thick and tapering, the whole tree leaning a little |
| Dioramas | Every building sits in a small arrangement: fence, path, steps, barrels, plants |

Tried as two trial models beside the current ones, `bld_house_small_s` and
`env_tree_pine_s` (see the DEVLOG entry of the same day).


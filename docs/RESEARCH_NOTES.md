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

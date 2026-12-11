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

## YouTube channel "Coding Quests" (looked at on 11 December 2026)

A Godot channel about why games feel good or bad. **Only the list of video titles could be
read; no video was watched**, so nothing below is taken from a video's content. These titles
match open questions in this project, and are worth the owner's time to watch:

| Title | Why it matters here |
| --- | --- |
| Why Your Character Feels Like a Sliding PNG | Movement feel; our player is still a capsule that slides |
| Why Your Camera Makes Movement Feel Bad | The follow camera's smoothing and distance |
| Why Games Ignore Buttons You Definitely Pressed | Input buffering: an axe press during the swing's pause is lost today |
| Why Button Mashing Works So Well | The axe is the only weapon now |
| Why Getting Hit in Your Game Feels Unfair | Zombie attacks have no warning and the player has no brief protection after a hit |
| Why Your Enemies Look So Stupid / How to Make Simple Enemies Fun to Fight | The horde's behaviour |
| Why More Effects Can Make Your Game Feel Worse | Before group 3.3 (effects and game feel) |
| Why Good Animations Can Still Look Wrong | The zombie's shamble and attack |
| Why 3D Games Look Bad in Godot / Is Godot Why Your Game Looks Bad? | Lighting, which is still a placeholder |
| How Open World Games Fake Forests | The map's boundary of trees (group 3.2) |
| How Games Teach You Without a Tutorial | First-day prompts (group 4.2) |

If the owner names a video and what it says, the agent can apply it.

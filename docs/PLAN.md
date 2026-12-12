# Low-poly zombie horde game: build plan

Dec 11, 2026 · @Davidson

## How to use this plan

This plan builds one small game to release first: a single village map where the player scavenges by day and survives a zombie horde at night, with every asset made by us and every model built by script in Sculta. The bigger vision (snow, city, mountains, weather, travel, more story) follows as separate small releases.

- **For the agent:** this document is saved as `docs/PLAN.md`. Read it, `CLAUDE.md`, and the last three entries of `docs/DEVLOG.md` at the start of every session.
- **One task per session:** take the next unticked task from the current phase checklist, finish it, test it, and log it.
- **Phases run in order:** a phase starts only when the previous phase's "done when" check is true.
- **Two risk gates come before any content:** 50 zombies at 30 frames per second on the test phone, and one animated zombie made entirely by script. If either fails, apply the fallback in "Hard problems and chosen approaches" before continuing.
- **Task labels:** \[H\] the human does it, \[A\] the agent does it, \[D\] it needs the real phone.
- **New ideas:** these go into `docs/PARKING_LOT.md`. Nothing leaves that file until version 1 is live on Google Play.
- **Changed on 11 December 2026:** Sculta replaced Blender for all model building, at the owner's request. This file is the working plan; the reasons and the knock-on changes are in `docs/DECISIONS.md`.
- **Also changed on 11 December 2026:** Godot 4.8 replaced Godot 4.7.2, at the owner's request, and a review of the Phase 0 work corrected several statements in this file. Tasks and bullets that the owner did not write are marked "(added)". The reasons are in `docs/DECISIONS.md`, decisions 14 to 18.

## The game

A low-poly survival game for Android: scavenge an abandoned village for ammo and medkits during the day, then hold out against a zombie horde at night. Surviving three nights wins the map.

**Core loop**

1. Day (about 3 minutes): explore the village, pick up ammo and medkits, read story notes.
2. Dusk warning: 20 seconds to reach a spot the player can defend.
3. Night (about 2 minutes): the horde spawns at the map edges and chases the player.
4. Dawn: surviving zombies burn off, and the next day starts with a bigger horde.
5. The run ends when the player dies or survives night three.

The timings are starting values, stored in one balance resource and tuned during playtesting.

**In version 1**

- One map: a village of 8 to 10 buildings on a ground of roughly 100 by 100 metres
- One player character, one pistol, one melee attack
- One zombie type with two colour and shape variants, up to 50 on screen
- Three pickups: ammo, medkits, story notes
- Day and night cycle with a lighting and music change
- Five story notes, plus a short text intro and ending
- Touch controls, with keyboard and mouse for testing on PC
- Main menu, pause, settings, results screen, and a saved best result
- Every model, animation, texture, sound, music track, and interface graphic made by us
- A free download with no ads and no purchases

**Not in version 1**

- Open world or travel between areas
- Extra biomes, weather, rivers, mountains, or a city
- Building interiors, except one optional barn
- Vehicles the player can drive, crafting, base building, or an inventory screen
- Extra weapons or zombie types
- Cutscenes, voice acting, or non-player characters
- Multiplayer
- Analytics, ads, or in-app purchases (the one-time unlock arrives with the first expansion)
- Any third-party asset: no asset packs, animation libraries, sample packs, or model generators

**Naming and originality**

The game takes its mood from Days Gone and Project Zomboid, but uses none of their names, characters, creature names, or distinctive designs.

## Technical setup

The project uses Godot 4.8 with GDScript and Sculta driven by `.sculta` scripts, targeting Android phones in landscape, and is developed and tested on PC first.

| Area | Choice | Notes |
| --- | --- | --- |
| Engine | Godot 4.8 stable, Standard build | Godot 4.8 stable is out and has no patch release (4.8.1) yet, checked on 11 December 2026. The owner chose to move from 4.7.2 now, before any game code exists. Every automatic check passes on it; see `docs/DECISIONS.md`, decision 14 |
| Language | GDScript with static typing | Godot 3 syntax is the most common AI mistake |
| Modelling tool | [Sculta](https://github.com/wrong-nebula/sculta) 0.4.6, pinned to commit `739a894` | A small headless modelling engine that builds meshes from short scripts. It is young and changes quickly, so move to a newer commit only on a Git branch |
| Sculta install | `tools/setup_sculta.sh`: a native build with Rust (`cargo`), or the npm build when Rust is missing, which needs only Node.js 18 or later | Built into `.tools/`, which Git ignores; nothing is added to the PATH |
| Asset production | Sculta from the command line, run for every asset by `tools/build_assets.sh` | Every asset is a script in Git, so it can be rebuilt exactly; the same script gives the same file byte for byte on the same Sculta build (the Rust build and the npm build differ in the last digits of a few numbers for round shapes) |
| Asset exploration | Sculta's MCP server (`sculta-mcp`, set up for Claude Code in `.mcp.json`) and Sculta's skill file in `.claude/skills/sculta/` | For trying shapes interactively. It runs no code, and `.mcp.json` starts it with `--root`, so it can write and overwrite model and picture files only inside this repository. Still use it only locally, with the project under Git and no personal files open. Anything worth keeping is copied into a script in `art_src/` |
| Tests | GUT 9.7.1, run headless by `tools/run_tests.sh` | Copied unchanged into `game/addons/gut/`; its editor plugin stays switched off |
| Android toolchain | OpenJDK 17 or newer, Android SDK Platform 36 with build-tools 36.1.0, Godot's Gradle build template | Set up as in Godot's [Exporting for Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) guide |
| Android build | App bundle, target API 36, minimum API 29, arm64-v8a, landscape | Play requires [API 36](https://support.google.com/googleplay/android-developer/answer/11926878) and 16 KB page support. Godot 4.8 refuses a minimum below 24 (as 4.7.2 did), so the first choice of 23 is not possible. The owner chose 29 (Android 10), which Godot expects for the Mobile renderer |
| Renderer | Mobile | Check the Compatibility renderer once per phase as the fallback |
| Physics | Jolt, switched on in the project settings, `CharacterBody3D` for the player only | Zombies are not physics bodies; see "Hard problems" |
| Camera | Fixed angled top-down view, about 55 degrees, following the player | Simplest touch controls and cheapest to render |
| Touch input | Godot 4.8's built-in `VirtualJoystick` node | No custom joystick code needed |
| Version control | Git, with Git LFS for `.png`, `.wav`, `.ogg`, `.glb` | Private remote plus a second off-site backup |
| Performance target | 30 frames per second on a low-end Android phone | Starting budget per frame: 150,000 triangles and 120 draw calls, adjusted after profiling |

Version numbers are as of 11 December 2026, and several came from secondary sources. Confirm each on its official page on install day and record the exact versions in `docs/VERSIONS.md`.

**Folder layout**

```
repo/
  CLAUDE.md          standing instructions for the agent
  .mcp.json          Sculta's MCP server for Claude Code
  .claude/skills/    Sculta's skill file for the agent
  docs/              PLAN.md, DEVLOG.md, SCOPE_V1.md, PARKING_LOT.md,
                     DECISIONS.md, RISKS.md, VERSIONS.md
  game/              the Godot project
    scenes/          player, zombie, pickups, maps, ui
    scripts/         one script per scene, same name as the scene
    autoload/        GameState, AudioManager, SaveManager
    assets/          imported .glb, textures, audio, ui
    tests/
    addons/gut/      the GUT test framework (test code only, not shipped)
  art_src/           Sculta generators (one .sculta script per asset)
    lib/             shared macros and the palette, added to every generator
    specs/           one short spec file per asset
    anim/            pose tables, one per animation clip
    selftest/        the 1 metre cube that tools/build_assets.sh checks first
  art_out/           exported .glb files and preview images
  audio_src/         recordings and synth project files
  tools/             run_tests.sh, build_assets.sh, export_android.sh,
                     setup_sculta.sh, sculta.sh, sculta_mcp.sh, godot_env.sh
  .tools/            Sculta built for this machine (ignored by Git)
  build/             test logs, reports and exports (ignored by Git)
```

**Commands the agent uses**

```
godot --headless --path game --import
tools/run_tests.sh
tools/build_assets.sh
godot --headless --path game --export-release "Android" ../build/game.aab
tools/sculta.sh spec
tools/sculta.sh spec --topic uv
tools/sculta.sh spec --topic scene
tools/build_assets.sh <name>
```

The export preset name in the command must match the name in `export_presets.cfg`.

The two `--topic` commands print what the plain `spec` command leaves out: vertex colours (`vcolor`) and `flat()` under `uv`, and pivots, groups and parts under `scene`. The last command builds one generator, for example `tools/build_assets.sh prop_crate_a`. It puts the shared files from `art_src/lib/` in front and writes `art_out/<name>.glb` and `art_out/<name>.png`. Running Sculta directly on a generator does not work once the generator uses the shared library, because Sculta reads one file only.

## Rules for the agent

These rules apply to every session and take priority over any single request.

**Scope and process**

1. Read `CLAUDE.md`, `docs/PLAN.md`, and the last three `docs/DEVLOG.md` entries before writing anything.
2. Work on one task from the current phase. If a request falls outside `docs/SCOPE_V1.md`, say so and add it to `docs/PARKING_LOT.md` rather than building it.
3. Every task has a "done when" statement. Run `tools/run_tests.sh` and a headless launch before calling a task done.
4. After each task, write the exact steps the human should use to test it, then add a dated line to `docs/DEVLOG.md` and suggest a commit message.
5. If something is unclear or a fix fails twice, stop and explain the problem in plain words. Do not rewrite unrelated files.

**Code**

6. Use Godot 4.8 GDScript only. Never use Godot 3 names: `KinematicBody`, `yield`, `export var`, `onready var`. Use `CharacterBody3D`, `await`, `@export`, `@onready`.
7. Add static types to every variable, parameter, and return value.
8. Give every scene one script with one job, under about 150 lines. Connect scenes with signals, not hard-coded paths into other scenes.
9. Do not hand-edit `.tscn` files beyond small property changes. Build scenes in code or keep scene files small, because resource IDs break easily.
10. Put every tunable number (speeds, health, timings, horde size, loot) in exported variables or the balance resource.
11. Route all player-facing text through `tr()` so translation is possible later.
12. Add no plugins or add-ons without asking first.
13. Keep the performance target in mind: 30 frames per second on the low-end test phone with the full horde on screen.

**Assets**

14. Use no third-party assets of any kind. Do not load downloaded models into Sculta, and do not add other model generators or asset libraries.
15. Use grey boxes and capsules in the game until the asset pipeline phase.
16. Build every model as a parameterised Sculta script in `art_src/` (named values and `def` macros), from Sculta's primitives and operations, using the shared macros in `art_src/lib/`. Never hand-model something that cannot be rebuilt from its script.
17. Run the validator and the preview render on every asset build. An asset is not done while the validator reports a failure.
18. Judge assets from the preview images and the game camera, not from the script alone. Stop after three revision rounds and accept "good enough".
19. Sculta is newer than the agent's training. Read `.claude/skills/sculta/SKILL.md` or run `tools/sculta.sh spec` before writing a Sculta script, and never pass `--no-strict` to make a model pass.

## Phases and gates

Six phases take version 1 from an empty repository to a Play Store release, and two risk gates in phases 1 and 2 must pass before any content is produced.

| Phase | What happens | Done when | Rough time |
| --- | --- | --- | --- |
| 0. Tooling, pipeline, accounts | Tools installed, repository and agent files set up, Android export working | A blank scene runs on the phone and Claude builds a cube with Sculta. (The Play account and testers moved to Phase 5 on 11 December 2026, at the owner's request) | 2 to 3 weeks |
| 1. Grey-box prototype | Player, combat, horde, and the day and night loop, all with primitive shapes | **Gate 1:** 50 capsule zombies hold 30 frames per second for 5 minutes on the test phone, and a full three-night run can be won and lost | 4 to 8 weeks |
| 2. Asset pipeline proof | Shared asset library, validator, and preview renders; one crate, one house, and one animated zombie taken from script to phone | **Gate 2:** 50 animated zombie models hold 30 frames per second on the test phone | 3 to 5 weeks |
| 3. Version 1 content | All characters, animations, village pieces, effects, sound, and music | The full village holds 30 frames per second during a night horde, and no zombie gets stuck in 20 test runs | 8 to 14 weeks |
| 4. Shell, story, polish | Menus, settings, saving, story notes, onboarding, performance pass, outside playtests | A stranger installs the game and finishes or fails a run with no help | 4 to 6 weeks |
| 5. Play Store release | App bundle, store listing, closed test, production access, staged rollout | The game is public and its crash rate is visible in Play Console | 4 to 6 weeks, mostly waiting |

The times are rough estimates for 10 to 15 hours a week, which puts version 1 at about 6 to 10 months.

A new personal Play Console account needs [12 testers opted in for 14 continuous days](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) before production access. The plan first started tester recruitment in phase 0; the owner moved it to Phase 5 on 11 December 2026, so allow at least three extra weeks there for the account check and the 14-day test.

**After version 1**

Each later release is its own small plan with its own checklist, built only after version 1 is live.

| Release | Contents |
| --- | --- |
| 6. First expansion | Map-select screen, a snow map that reuses the village kit, and the one-time unlock purchase |
| 7. Weather | Rain, fog presets, and lightning, reusable on every map |
| 8. Weapons | One new weapon per release: shotgun, rifle, crossbow, thrown fire bottle |
| 9. Zombie types | One new type per release: runner, brute, screamer |
| 10. City map | Denser building kit and occlusion culling; profile before building |
| 11. Mountains and river map | Terrain chunks, river shader, bridge chokepoints |
| 12. Story expansion | More notes, radio messages recorded in your own voice, a chapter structure across maps |

## Milestones and reviews

Added on 11 December 2026, at the owner's request. The owner reviews the game at milestones, not after every task. Between milestones the agent steers: it picks the next unticked task, finishes it, tests it, logs it, pushes it, and goes on to the next without waiting.

| Milestone | Task groups | What the owner reviews | Needs the phone |
| --- | --- | --- | --- |
| M0. Tools ready | Phase 0 | The test build installs and starts; the web page opens | Yes |
| M1. Move and fight | 1.1, 1.2 | Running around the arena, shooting and hitting one zombie, dying | Yes, for the feel of the controls |
| M2. Horde (gate 1) | 1.3 | Five-minute test with 50 zombies: frame rate and heat | Yes |
| M3. Core loop | 1.4 | Several full three-night runs: can it be won and lost, is it fun | Either |
| M4. Asset pipeline | 2.1, 2.2 | The palette, the asset catalogue page, the crate, the house and the walking zombie | Either |
| M5. Animated horde (gate 2) | 2.3 | Five-minute test with 50 animated zombies; does the shamble look right | Yes |
| M6. Characters and village | 3.1, 3.2 | The village layout and a night horde in it | Yes |
| M7. Effects and sound | 3.3, 3.4 | Hits, kills and nightfall with the sound off, then with it on | Yes |
| M8. Menus and story | 4.1, 4.2, 4.3 | Every screen, saving, the notes, the first-day prompts | Yes |
| M9. Polish | 4.4 | A thirty-minute session; outside playtesters | Yes |
| M10. Release | Phase 5 | The store listing and the closed test | Yes |

How it works:

- **Inside a milestone** every task still gets its tests, a devlog entry with test steps, a commit, and a push to the session branch and to `main`. The owner does not have to read these as they come.
- **At a milestone** the agent stops and hands over the web page with the newest build (the owner tests mostly in the browser; the agent builds an `.apk` only when the owner asks, or when a review is about performance on the phone, as at M2 and M5, and then it asks first), a short list of what to try, what it could not check itself, and the questions it needs answered.
- **The review is the gate.** The owner says "passed", or says what is wrong; the agent fixes that first.
- **One milestone ahead at most.** While a review is waiting, the agent may work on the next milestone, but never on the one after it. It never builds content past a failed or unreviewed gate (M2 and M5).
- **Tasks only the owner can do** (marked \[H\], such as recordings, music, story text and store forms) are listed in the hand-over of the milestone before they are needed.
- **The owner can stop or redirect at any time.** New ideas still go to `docs/PARKING_LOT.md`.

## Asset pipeline

Every model is produced by a Sculta script run from the command line, checked by a validator, previewed as images, and exported as a `.glb` file; nothing is downloaded. Sculta builds still meshes only, so skeletons and animations are added by script in Godot (see "Characters").

**Conventions**

- **Units:** 1 Sculta unit is 1 metre, with Z up while modelling. Characters face the negative Y axis in Sculta.
- **Export:** glTF binary (`.glb`), Y up, triangulated, with every named part kept (Sculta's `--scene` option).
- **Origins:** props at bottom centre; modular wall pieces at the bottom-left corner on a 1 metre grid (set with Sculta's `pivot`).
- **Names:** category, name, variant, as in `prop_crate_a`, `bld_house_small_a`, `chr_zombie_base`.
- **Collision:** each generator builds a simple collision part named after the asset with the ending `_colonly`, as in `prop_crate_a_colonly`, and names the part you see `prop_crate_a_mesh`. Godot turns the `_colonly` part into a static body on import ([Godot import suffixes](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html)). The ending must be part of the part's name; putting it on a Sculta group does nothing. A small Godot import script swaps in a plain box shape where a box fits. Navigation-only geometry can use the ending `_navmesh` in the same way (Godot turns the part into a navigation region), but Sculta only builds closed shapes, so the underside and the sides of such a part count as walkable too. The plan therefore bakes navigation in Godot from the village scene (task 3.2) and uses `_navmesh` parts only if that is not enough.
- **Colour:** one shared palette of 32 to 64 named colours and one material for almost everything. Sculta exports no textures, so each face carries its palette colour as a vertex colour and the one Godot material reads it. Godot 4.8 does not do all of this by itself: an imported model gets a separate material for every part, and its colours come out much darker than in Sculta's preview (measured on the Compatibility renderer), so the Godot import script below sets the one material and corrects the colours. Sculta's written reference still says vertex colours are not exported; the locked build does export them, and `tools/build_assets.sh` checks that on every run. Two known colour traps are in `docs/RISKS.md`, risks 4 and 7.
- **Looping animations:** names end in `loop`, as in `walk_loop`, and the script that builds the clip sets its loop flag. Check the flag in Godot.
- **Style:** boxy, faceted low-poly built from boxes, low-segment cylinders, cones, and squashed low-segment spheres. Silhouette first, detail second.

**Starting triangle budgets** (to be confirmed by profiling on the phone)

| Asset | Triangles |
| --- | --- |
| Player | 1,500 to 2,500 |
| Zombie | 800 to 1,500 |
| Building exterior | 300 to 2,000 |
| Vehicle wreck | 300 to 800 |
| Tree | 100 to 400 |
| Small prop | 20 to 300 |

**Shared scripts in `art_src/`** (written in phase 2)

- `lib/asset_lib.sculta`: unit constants, reusable part macros, and the shared defaults (faceted normals, origin at bottom centre). The build adds it to the front of every generator, and the export settings are locked in `tools/build_assets.sh`.
- The validator (`tools/validate_asset.sh`, a shell script that reads the report Sculta writes for each model; `tools/build_assets.sh` runs it on every build): checks triangle count against budget, bounding-box size against the spec, origin position, a closed mesh with faces pointing outward (Sculta's strict check), no loose pieces (the `components` number in Sculta's report is 1; strict mode does not check this), the name pattern, and that every face has a palette colour and no separate material. A face that lost its colour comes out plain white, it does not go missing, so the colour check compares every face with the palette.
- The preview script (single-model pictures are made by `tools/build_assets.sh` with Sculta's renderer; contact sheets by a small Godot script in `tools/`): renders front, side, three-quarter, and top images from fixed cameras beside a 1.8 metre human silhouette, plus contact sheets for animations. Model images come from Sculta's own renderer; contact sheets are rendered by Godot, because animations exist only there. Godot cannot draw pictures in `--headless` mode, so this step opens a Godot window for a moment; on a machine without a screen it needs a virtual one (`xvfb-run` on Linux). Collision and navigation parts must be left out of the pictures. Today `tools/build_assets.sh` draws every part, so a collision box hides the model, and Sculta has no option to leave a part out; the preview step therefore renders a second time from a copy of the script with `del("<name>_colonly")` added at the end.
- `lib/palette.sculta`: the palette as one macro per named colour, in muted post-apocalyptic tones with blood red and warning yellow, plus a swatch sheet image for approval.
- (added) The asset catalogue: one HTML page, written again by every `tools/build_assets.sh` run, that lists every asset with its preview picture, triangle count, and its number of revisions and their dates taken from Git. Each model can be turned in the browser with [`<model-viewer>`](https://modelviewer.dev/) (open source, Apache 2.0). The viewer is only a tool for looking; it is never part of the game. Git stays the record of revisions and the page only shows it.
- (added) The Godot import script (in `game/`, because Godot runs it when a model is imported): gives every imported model the one palette material, converts the vertex colours so they look as they do in Sculta's preview, and swaps in a plain box collision shape where a box fits.

**Steps for every model**

1. \[H\] Write a one-paragraph spec with dimensions in `art_src/specs/<name>.md`.
2. \[A\] Write the generator script with named parameters, using Sculta's primitives and operations only.
3. \[A\] Give every face a palette colour, set faceted normals, and set the origin.
4. \[A\] Add the collision part, and for buildings a floor that suits the navigation mesh.
5. \[A\] Run the validator and fix every failure.
6. \[A\] Render previews and compare them with the spec for proportion and readability from above.
7. \[H\] Approve or ask for changes, three rounds at most.
8. \[A\] Export to `game/assets/`, re-import, and check the model in Godot at game camera distance.
9. \[A\] Commit the generator and its output with a message naming the asset.

**Characters**

- **Mesh:** about 12 primitive parts (head, torso, pelvis, upper and lower arms, hands, upper and lower legs, feet) built in Sculta as separate named parts that overlap slightly at the joints, each with its origin at its joint. A build script in Godot joins them into one mesh.
- **Skinning:** every vertex is bound fully to one bone, assigned by the Godot build script from the part's name. No weight painting.
- **Skeleton:** one custom skeleton of 16 to 20 bones, built by the Godot build script from the part hierarchy and named to match Godot's humanoid profile (Hips, Spine, Chest, Neck, Head, LeftUpperArm, and so on). The player and all zombies share it, so animations are reusable.
- **Variants:** zombie variants come from generator parameters such as hunch, torn clothing, and colour.

**Steps for every animation**

1. \[A\] Write the clip as a table of key poses (bone, rotation, frame) in `art_src/anim/`.
2. \[A\] Generate keyframes with eased interpolation.
3. \[A\] Build the clip into the character's animation library under its final name with the Godot build script.
4. \[A\] Render a contact sheet of key frames from the side and front.
5. \[H\] Review the contact sheet.
6. \[A\] Rebuild the character scene and check the loop flag in Godot.
7. \[A\] Connect the clip in the `AnimationTree`.
8. \[H\] Watch it in game on the phone.

In Godot, a small state machine and an idle-to-walk-to-run blend drive the clips, and code adds cheap procedural layers on top: torso twist toward the aim target, per-zombie sway and speed variation, and a hit flinch.

**Version 1 asset inventory**

| Category | Items | Made with |
| --- | --- | --- |
| Characters (2) | `chr_player`, `chr_zombie_base` with two variants | Sculta parts, shared skeleton built in Godot |
| Animations (13) | Player: idle, walk, run, aim idle, shoot, melee, hit, death. Zombie: idle sway, shamble, attack, hit, death | Pose tables turned into clips by the Godot build script |
| Weapons (2) | Pistol, melee tool | Sculta script |
| Building kit | Walls of 2 and 4 metres, door wall, window wall, corner, floor, gable roof pieces, porch, chimney | Kit generator |
| Buildings (8 to 10) | Three small houses, two large houses, barn, chapel, shop, garage, shed | Assembly script using the kit |
| Props (29) | Crate, barrel, two car wrecks, pallet, fence segments, gate, lamp post, power pole, mailbox, bench, well, haystack, tyre pile, sandbags, barricade, bin, sign, cart, logs, three rocks, two bushes, three trees, dead tree | Sculta script |
| Pickups (3) | Ammo box, medkit, paper note | Sculta script plus an outline shader |
| Ground | 120 by 120 metre ground with dirt paths, a road strip, and a boundary of hills and trees | Sculta script |
| Effects (8) | Muzzle flash, tracer, blood splat, hit spark, dust puff, zombie death puff, pickup sparkle, barrel fire | Godot particles with five or six script-drawn textures |
| Shaders | Palette material, emissive variant, sky, fire, outline and hit flash | Godot shaders |
| Interface (about 35) | Health bar, ammo counter, day and night indicator, joystick visuals, fire, melee, reload, heal and pause buttons, menus, note reader, icons, panel and button frames | SVG written by the agent, or shapes drawn in Godot |
| Font (1) | One interface font with numerals | See "Open decisions" |
| Sound effects (about 30) | Gunshot, dry fire, reload, melee swing and hit, footsteps on dirt and wood, six zombie groans, zombie attack and death, player hurt and death, pickups, interface clicks, note open, dusk and dawn stings, wind loop, crickets loop, horde rumble | Own recordings and synthesis, edited in Audacity |
| Music (4) | Menu theme, day ambience, night tension loop, win and lose stings | Own composition |
| Store graphics (4) | App icon with adaptive layers, 1024 by 500 feature graphic, at least four landscape screenshots, optional short trailer | Rendered in Godot, with Sculta's preview renders |

That is about 57 models and kit pieces (2 characters, 2 weapons, about 10 kit pieces, up to 10 buildings, 29 props, 3 pickups and the ground). With nine steps per model, eight per animation, and four per sound, version 1 comes to about 740 separate actions. (Recounted on 11 December 2026 at the owner's request; the plan first said roughly 85 models and about 1,300 actions.)

## Hard problems and chosen approaches

Two problems decide whether the game ships: animating characters without any animation library, and running 50 animated zombies at 30 frames per second on a cheap phone. Each problem below has a chosen approach and a fallback.

| Problem | Chosen approach | Fallback if it fails |
| --- | --- | --- |
| Character animation with no libraries | Rigid-segment characters on one shared skeleton, key-pose tables written as scripts, procedural sway and twist added in Godot. Sculta has no skeletons or animation, so a Godot build script makes the skeleton, the skinning, and the clips | A stylised toy-figure look with snappy, exaggerated poses that hides stiffness |
| 50 zombies on a low-end phone | One `HordeManager` that owns all zombies as data, with a flow field, pooling, staggered updates, and animation level of detail | Cap the horde at 30 visible zombies and carry the threat with spawn waves and sound |
| Models that fit together | One shared `asset_lib.sculta`, the validator, fixed-camera previews, and a modular kit on a 1 metre grid | Simplify shapes further; a faceted style hides imperfection |
| Organic shapes (trees, rocks, bodies) | Build from primitives: cones and cylinders for trees, squashed low-segment spheres for rocks, boxes and capsules for bodies | Lower the detail and lean on colour and silhouette |
| Day and night lighting on mobile | Fully real-time: one sun or moon light animated by a script, short shadow range, ambient and fog colours blended over time, emissive windows and fires | A "Low" graphics setting with all shadows off |
| Shader stutter on first use | Spawn every effect once off screen behind the loading screen | Fewer effect types |
| Sound with no sample packs | Synth generators for guns and interface sounds, your own recordings for footsteps, cloth, paper, and zombie groans | Simpler, fewer sounds with more variation in pitch |
| Play Store release steps | Open the account and recruit testers during phase 4 (the plan first said phase 0); follow the phase 5 checklist | None; the waiting period is fixed |
| Terrain for later maps | Heightmap meshes built by script in Sculta (its `sheet` shape takes a grid of heights), split into 25 to 50 metre chunks with simple collision | Flatter maps with cliffs as separate pieces |
| One-time unlock (first expansion) | One non-consumable product through the official [Godot Google Play Billing plugin](https://github.com/godotengine/godot-google-play-billing/releases), with purchases queried at startup and acknowledged on purchase | Release the expansion free and add the purchase in a later update |

**Horde design**

- **No per-zombie navigation agents:** avoidance with many agents is too slow, and zombies are plain nodes, not physics bodies.
- **Flow field:** bake the village navigation, then every 0.25 to 0.5 seconds compute a field on a 1 metre grid that points toward the player. Each zombie reads the cell it stands in.
- **Separation:** a spatial hash with 2 metre cells keeps zombies from stacking.
- **Staggered thinking:** split zombies into three or four groups and run the decision step for one group per frame; movement is smoothed every frame.
- **Hits:** the player's shots are hitscan tests against a simple list of zombie capsules kept by the manager.
- **Pooling:** create 60 zombies at load and reuse them; never free one during a night.
- **Animation level of detail:** zombies within about 15 metres use a real skeleton; farther ones animate at a lower rate. If that is still too slow, far zombies have no skeleton at all: each body part is drawn for every far zombie in one batch (a `MultiMesh` per part), posed from the same pose tables. If that is still too slow, bake the animation into a texture and draw far zombies with one `MultiMesh`, as the plan first said.

There is no reliable public benchmark for zombie counts on phones in Godot, so the 50-zombie target is a goal that gate 1 tests, not a promise.

**Things still to confirm before release**

- [ ] \[H\] Google Play's current policy on AI-generated content
- [ ] \[H\] The content rating the questionnaire gives a violent zombie game
- [ ] \[H\] The licence terms of each audio tool used
- [ ] \[H\] The game's title is free of trademark and store-name clashes

## Phase checklists

The checklists below are the working task list for version 1; tick each task when its group's "done when" check passes.

### Phase 0: Tooling, pipeline, accounts

**0.1 Machine setup**

- [ ] \[H\] Install Godot 4.8 Standard and record the exact version in `docs/VERSIONS.md`
- [ ] \[H\] Install Rust (for the native Sculta build) or Node.js 18 or later (for the npm build), and add `godot` to the PATH
- [ ] \[H\] Install Git and Git LFS, and run `git lfs install` once on each computer
- [ ] \[H\] Install OpenJDK 17 or newer and the Android SDK (Platform 36, build-tools 36.1.0, platform-tools, command-line tools), accept the SDK licences, and set both paths in Godot's Editor Settings (`docs/VERSIONS.md` says which folders Godot 4.8 looks in by itself)
- [ ] \[H\] Download the Godot 4.8 Android export templates and install the Android build template in the project
- [ ] \[H\] Approve the Sculta MCP server when Claude Code first asks, and confirm Claude can list the parts in a Sculta scene

Done when: `godot --version` and `tools/sculta.sh --version` print the locked versions, and Claude creates a cube with Sculta.

**0.2 Repository and agent files**

- [x] \[A\] Create the folder layout from "Technical setup"
- [x] \[A\] Write `.gitignore` (including `.godot/` and `build/`) and `.gitattributes` with Git LFS for `.png`, `.wav`, `.ogg`, `.glb`
- [ ] \[H\] \[A\] Write `CLAUDE.md` from "Rules for the agent"
- [x] \[A\] Create `docs/DEVLOG.md`, `docs/SCOPE_V1.md` (copied from "The game"), `docs/PARKING_LOT.md`, `docs/DECISIONS.md`, `docs/RISKS.md`
- [x] \[A\] Write `tools/run_tests.sh`, `tools/build_assets.sh`, and `tools/export_android.sh`, with `tools/setup_sculta.sh` to install Sculta
- [ ] \[H\] Create a private remote repository and a weekly off-site backup

Done when: on a fresh clone, `tools/build_assets.sh` and `tools/run_tests.sh` succeed with no manual steps.

**0.3 First build on the phone**

- [ ] \[H\] Choose and obtain the low-end test phone (3 to 4 GB of memory, entry-level graphics chip, Android 13 or later)
- [ ] \[H\] \[D\] Enable developer options and USB debugging, and confirm `adb devices` lists the phone
- [x] \[A\] Create the Android export preset: Gradle build on, arm64-v8a, target API 36, minimum API 29, landscape, Mobile renderer
- [ ] \[H\] Create the upload keystore, store its passwords in a password manager, and back the file up in two places
- [ ] \[A\] \[D\] Export an empty 3D scene with a frame-rate label and install it on the phone
- [x] \[A\] (added) Web test build: a "Web" export preset, `tools/export_web.sh`, and a GitHub Actions workflow that puts the build on GitHub Pages. For quick looks in a browser only; it uses the OpenGL renderer, so it never answers a performance question
- [x] \[H\] (added) Switch GitHub Pages on for the repository (Settings, Pages, Source: GitHub Actions) and merge the work into `main`

Done when: the empty scene runs on the phone at the display's full frame rate.

### Phase 1: Grey-box prototype

**1.1 Player and camera**

- [x] \[A\] `Player` scene: `CharacterBody3D`, capsule, placeholder mesh, and a typed script with speed, acceleration, and gravity
- [x] \[A\] Input map: move, aim, fire, melee, reload, heal, pause, for keyboard, mouse, and gamepad
- [x] \[A\] Angled top-down follow camera with smoothing and a camera-shake function
- [x] \[A\] Touch layout: `VirtualJoystick` in dynamic mode on the left; fire, melee, reload, and heal buttons on the right
- [x] \[A\] Grey test arena of 100 by 100 metres with box obstacles
- [ ] \[H\] \[D\] Playtest movement on PC, then on the phone

Done when: the player runs around the arena on the phone and the controls feel responsive.

**1.2 Combat**

- [x] \[A\] Auto-aim at the nearest visible zombie within a cone in front and 15 metres, with a settings toggle (the owner chose a 120 degree cone on 11 December 2026, and the body turns before the gun fires; the plan first said 30 degrees)
- [x] \[A\] Hitscan pistol: 12-round magazine, reserve ammo, reload timer
- [x] \[A\] Melee: short arc query, knockback, cooldown
- [x] \[A\] `HealthComponent` with `damaged` and `died` signals, shared by player and zombies
- [x] \[A\] One placeholder zombie: chase, attack range, attack cooldown, death
- [x] \[A\] Unit tests for damage, ammo and reload states, and health limits

Done when: a zombie can be killed with the gun and with melee, the player can die, and all tests pass headless.

**1.3 Horde (gate 1)**

- [x] \[A\] `HordeManager` with a pool of 60 zombies, the flow-field grid, spatial-hash separation, and staggered think groups
- [x] \[A\] Spawners at the map edges and a wave director with a budget that rises each night (changed on 11 December 2026 after the owner's test: zombies appear in a ring around the player, out of view, and at an edge only as a fallback)
- [x] \[A\] On-screen debug readout: frames per second, frame time, zombies alive
- [ ] \[H\] \[D\] Five-minute soak test with 50 zombies; record frame rate and phone temperature in the devlog
- [ ] \[A\] If below 30 frames per second: profile with Godot's profiler, then apply staggering, cheaper queries, and the count cap

Done when: 50 capsule zombies hold at least 30 frames per second for five minutes on the test phone.

**1.4 Core loop**

- [x] \[A\] `GameState` autoload: day and night phase, night counter, win and lose signals
- [x] \[A\] Day timer, dusk warning, night with the horde, dawn; surviving night three wins
- [x] \[A\] Ammo, medkit, and note pickups with spawn points and a loot table per day
- [x] \[A\] Counts for ammo, medkits (with the heal button), and notes collected
- [x] \[A\] Placeholder day and night lighting: sun rotation and ambient colour blend
- [x] \[A\] One balance resource holding every timer, loot, and horde number
- [ ] \[H\] Play ten full runs and tune the balance resource

Done when: a three-night run can be won and lost, and it is fun with grey boxes. If it is not fun now, art will not fix it.

### Phase 2: Asset pipeline proof

**2.1 Shared asset library**

- [x] \[A\] Write `lib/asset_lib.sculta` as described in "Asset pipeline"
- [x] \[A\] Write the validator (`tools/validate_asset.sh`) with every listed check
- [x] \[A\] Write the preview script with fixed cameras, the scale silhouette, and animation contact sheets
- [x] \[A\] Write `lib/palette.sculta` and render the palette swatch sheet
- [x] \[A\] (added) Write the Godot import script described in "Asset pipeline" and check one colour against Sculta's preview
- [x] \[A\] (added) Write the asset catalogue page with `<model-viewer>`, built by `tools/build_assets.sh`; fix its viewer version in `docs/VERSIONS.md`
- [x] \[A\] (added) Follow `docs/ART_DIRECTION.md` (the owner's references of 11 December 2026) for the palette, the proof assets and the lighting
- [ ] \[H\] Approve the palette and collect five to ten reference screenshots of the target look

Done when: running any generator produces a `.glb`, preview images, and a validator report with no failures.

**2.2 Proof assets**

- [x] \[A\] `prop_crate_a` through all nine model steps
- [x] \[A\] Four wall kit pieces, then `bld_house_small_a` assembled by script
- [x] \[A\] `chr_zombie_base`: segmented mesh from Sculta, then the Godot build script for the shared skeleton and rigid skinning (done as rigid parts posed from the pose tables, with no skeleton node; decision 30)
- [x] \[A\] `shamble_loop` and `attack` animations through all eight animation steps
- [x] \[A\] In Godot: import, confirm loop flags, build the `AnimationTree`, and use the model for near zombies in the `HordeManager`

Done when: the grey-box village contains a real crate and house, and the zombie walks and attacks in game.

**2.3 Animated horde (gate 2)**

- [x] \[H\] \[D\] Repeat the five-minute soak test with 50 animated zombie models (owner, 11 December 2026: 90 frames per second in the phone's browser, build 21; how long it ran and the heat were not reported)
- [x] \[A\] If the frame rate drops: lower the animation update rate beyond 15 metres (done ahead in build 21: far zombies are redrawn every fourth frame)
- [x] \[A\] If still too slow: draw far zombies without skeletons, as one `MultiMesh` per body part posed from the pose tables (added; all zombies are drawn this way)
- [ ] \[A\] (not needed, gate 2 passed) If that is still too slow: write the animation-texture baker as a Godot script and draw far zombies with one `MultiMesh`
- [ ] \[H\] Judge the shamble at game camera distance; if it reads as robotic, switch to the toy-figure style

Done when: 50 animated zombie models hold at least 30 frames per second on the test phone.

### Phase 3: Version 1 content

**3.1 Characters and animation**

- [x] \[A\] `chr_player` generator on the shared skeleton (`chr_player_base`; the shared body is `art_src/lib/character.sculta`)
- [x] \[A\] Two zombie variants from generator parameters (replaced on the owner's word by the modular character system, decision 31: five archetypes exist and are the default horde since build 30; the owner measured 60 frames per second, the same as the box horde)
- [ ] \[A\] Pistol and melee tool models, with a hand attachment point on the skeleton (the axe `wpn_axe_a` is carried on the `right_hand` bone, build 32; the pistol waits until the owner wants the gun back)
- [ ] \[A\] Player animations through the animation steps: idle, walk, run, aim idle, shoot, melee, hit, death (idle, run, axe swing, hit and death are in, build 23; walk, aim idle and shoot wait for the pistol)
- [x] \[A\] Zombie animations through the animation steps: idle sway, hit, death (hit and death in build 32; a standing zombie sways by playing the shamble slowly)
- [ ] \[A\] Procedural layers in Godot: aim twist, per-zombie sway and speed variation, hit flinch

Done when: every animation plays correctly in game with no foot sliding visible at game camera distance.

**3.2 Village**

- [ ] \[A\] Complete the building kit, each piece through the model steps (three houses from the kit so far: red, cream, long blue)
- [x] \[A\] Assemble the 8 to 10 buildings with a layout script, doors closed (`village_layout.gd`: ten houses along one road; all ten are the one house model so far)
- [ ] \[A\] Build the props from the inventory, each through the model steps (so far: crate, fence, woodpile, campfire, two rocks, three pines, grass tuft)
- [x] \[A\] Build the ground, paths, road, and boundary (sand, grass clearing, road and lane, forest edge with unseen walls behind it)
- [ ] \[A\] Place everything in the village scene and bake the navigation mesh (placed, in batches; no navigation mesh: the horde uses the flow field, decision 30)
- [x] \[A\] Confirm the flow field routes zombies around buildings (tested: houses and trunks are blocked, the road is open, nobody appears inside a tree; 20 runs with a horde not yet done)
- [ ] \[A\] Set visibility ranges on small props and check draw calls in Godot's monitors
- [ ] \[H\] Review the layout for play: at least three escape routes, chokepoints, loot spots, clear sight lines from the camera
- [ ] \[H\] \[D\] Night-horde soak test in the finished village

Done when: the village holds at least 30 frames per second during a night horde on the phone, and no zombie gets stuck in 20 test runs.

**3.3 Effects and game feel**

- [ ] \[A\] Generate the particle textures by script
- [ ] \[A\] Build the eight effects and check each on the Compatibility renderer
- [ ] \[A\] Hit pause of about 40 milliseconds, camera shake, hit-flash shader
- [ ] \[A\] Blood decals with a fixed cap that recycles the oldest
- [ ] \[A\] Final day and night lighting: sun and moon light, shadow range, ambient and fog blends, sky shader, emissive windows and fires, player flashlight

Done when: a hit, a kill, and nightfall each read clearly on the phone with the sound off.

**3.4 Audio**

- [ ] \[H\] Record footsteps, cloth, paper, and zombie voices
- [ ] \[H\] \[A\] Generate gunshots, interface sounds, and stings with a synth tool
- [ ] \[H\] Edit every sound in Audacity (trim, normalise, fades) and export as OGG
- [ ] \[H\] Compose the four music tracks and check their loop points
- [ ] \[A\] Audio buses: Master, Music, Effects, Interface, Ambience
- [ ] \[A\] Pool of 16 positional audio players with a per-sound voice limit and a groan rate limiter
- [ ] \[A\] Day and night music crossfade and the horde-approach sting

Done when: with eyes closed, a listener can tell day, night, an approaching horde, and a successful hit.

### Phase 4: Shell, story, polish

**4.1 Screens and saving**

- [ ] \[A\] Scene flow: boot, main menu, intro text, game, results, ending text
- [ ] \[A\] Main menu: play, settings, notes, credits, quit
- [ ] \[A\] Pause menu, with automatic pause when the app loses focus
- [ ] \[A\] Results screen: nights survived, kills, notes found, best result
- [ ] \[A\] Settings: graphics quality (low, medium, high), 30 or 60 frame cap, music and effects volume, aim assist, control size and opacity, left-handed layout, vibration, screen-shake toggle
- [ ] \[A\] Save file in `user://` for settings, best result, and notes found, with a version number and a fallback for a corrupt file

Done when: quitting and reopening the app keeps settings, best result, and collected notes.

**4.2 Story and onboarding**

- [ ] \[H\] Write five story notes, the intro, and the ending, with original characters and setting
- [ ] \[A\] Note reader screen; notes stay collected across runs
- [ ] \[A\] First-day prompts for move, shoot, pick up, and heal; dismissible and shown once

Done when: a new player learns the controls from the prompts alone.

**4.3 Interface and accessibility**

- [ ] \[A\] Final interface art and the font
- [ ] \[A\] Safe-area margins for notches, tested at 16:9, 19.5:9, and 20:9
- [ ] \[A\] Touch targets of at least 48 density-independent pixels and text readable on a 5.5 inch screen
- [ ] \[A\] Colour-blind-safe interface colours and a directional damage indicator
- [ ] \[A\] Credits screen with Godot's licence notice and the notices for its bundled components

Done when: every screen is usable on the three aspect ratios with no clipped or covered controls.

**4.4 Performance and playtests**

- [ ] \[A\] Shader warm-up behind the loading screen
- [ ] \[A\] Texture compression and app size check
- [ ] \[H\] \[D\] Thirty-minute play session on the phone, watching for heat slowdown and memory growth
- [ ] \[H\] \[D\] Five outside playtesters, watched silently, with every point of confusion written down
- [ ] \[A\] Fix the top problems from the playtests

Done when: a stranger installs the game and finishes or fails a run with no help.

### Phase 5: Play Store release

**Accounts and testers** (moved here from Phase 0 on 11 December 2026, at the owner's request; until then the owner and the agent test the game themselves)

- [ ] \[H\] Create a personal Google Play developer account, pay the 25 US dollar fee, and complete identity verification
- [ ] \[H\] Recruit 15 to 20 people willing to stay opted in to a closed test for 14 days
- [ ] \[H\] Choose a working title and search the Play Store, trademark databases, and the web for clashes

Done when: the account is verified and at least 15 testers have agreed by name. Start these three tasks during Phase 4: they take weeks and need no finished game.

- [ ] \[A\] Release export: app bundle, release keystore read from environment variables, version code and name scheme
- [ ] \[H\] Create the app in Play Console and enable Play App Signing
- [ ] \[H\] \[D\] Upload to internal testing and install from the store link
- [ ] \[H\] \[A\] Store listing: title, short and full description, 512 by 512 icon, 1024 by 500 feature graphic, landscape screenshots, category, contact email
- [ ] \[H\] Publish a privacy policy page and complete the Data safety form truthfully (nothing collected, if no analytics or crash tools are included)
- [ ] \[H\] Complete the content rating questionnaire, answering accurately about violence and blood
- [ ] \[H\] Set the target audience to teens or adults, not children
- [ ] \[H\] Open the closed test and keep at least 12 testers opted in for 14 continuous days
- [ ] \[H\] \[A\] Fix bugs from the pre-launch report and tester feedback during the test
- [ ] \[H\] Apply for production access
- [ ] \[H\] Release to production with a staged rollout and watch crashes and freezes in Play Console

Done when: the game is public and its crash-free rate is visible in Play Console.

### After version 1: first expansion

These tasks stay closed until version 1 is live.

- [ ] \[H\] Choose the first expansion map (snow is the default, since it reuses the village kit)
- [ ] \[A\] Map-select screen and a map definition resource: scene, loot table, zombie mix, weather, nights to survive
- [ ] \[A\] Steps for every new map: spec, kit variants, layout script, navigation bake, lighting preset, loot and horde tuning, phone soak test, playtest, release notes
- [ ] \[A\] Add the Godot Google Play Billing plugin and one non-consumable product
- [ ] \[A\] Purchase flow: query purchases at startup, grant only when the state is purchased, acknowledge the purchase, save the unlock locally, and make granting safe to repeat
- [ ] \[H\] \[D\] Test buying and restoring with licence-tester accounts on a testing track
- [ ] \[H\] Enrol in Play's reduced service-fee tier, set the price and tax details, and update the Data safety form and store text

Done when: a tester buys the unlock, restarts the app, and still has it.

## Open decisions

Ten choices are still the human's to make, and each has a default the plan uses until it changes.

| Decision | Default in this plan | Decide by |
| --- | --- | --- |
| Test phone | The cheapest suitable Android phone available; it sets the horde size | Phase 0 |
| Game title | Untitled working name, checked for clashes | Phase 0 |
| Play account type | Personal, accepting the 12-tester rule | Phase 0 |
| Oldest Android version supported | Decided on 11 December 2026: Android 10 (API 29). Godot 4.8 refuses anything below 24, and its Mobile renderer expects Vulkan, which Godot counts on from API 29. With 29 no phone falls back to the untested OpenGL renderer because of its Android version. The second line of the test scene's label shows which renderer is running | Decided |
| App package name | Decided on 11 December 2026: `com.davidson.game.one`, set in both export presets. Google Play never lets it change after the first upload | Decided |
| Shooting on touch | Auto-aim at the nearest zombie with a fire button | Phase 1 |
| Character style | Rigid-segment low-poly; toy-figure look if gate 2 animation reads as robotic | Phase 2 |
| Font | A self-made simple font, since an open-licensed font is still someone else's work | Phase 4 |
| Audio tools | Audacity plus one synth tool and one music tool the human is comfortable with | Phase 3 |
| Unlock price | A low single-digit price, set after seeing how version 1 is received | First expansion |

## Sources

The technical choices come from a research report dated 11 December 2026; Sculta was chosen after it and checked by running it. These are the official pages to recheck before installing or publishing.

- [Godot: Exporting for Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)
- [Godot: Exporting projects from the command line](https://docs.godotengine.org/en/latest/tutorials/export/exporting_projects.html)
- [Godot: Import suffixes for collision and navigation](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html)
- [Godot: Retargeting 3D skeletons](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html)
- [Godot: Android in-app purchases](https://docs.godotengine.org/en/stable/tutorials/platform/android/android_in_app_purchases.html)
- [Godot Google Play Billing plugin releases](https://github.com/godotengine/godot-google-play-billing/releases)
- [Sculta repository](https://github.com/wrong-nebula/sculta)
- [Sculta: agent setup runbook](https://github.com/wrong-nebula/sculta/blob/main/docs/agent-setup.md)
- [Sculta: language and formats reference](https://github.com/wrong-nebula/sculta/blob/main/docs/reference/language-and-formats.md)
- [Google Play: testing requirements for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Google Play: target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878)
- [Google Play: service fees](https://support.google.com/googleplay/android-developer/answer/112622?hl=en)

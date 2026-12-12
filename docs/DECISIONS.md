# Decisions

Each entry says what was decided, why, and who decided. Newest last. When a decision changes,
add a new entry instead of rewriting the old one. A sentence that turned out to be wrong is
corrected in place and marked "(corrected)".

## 11 December 2026

### 1. Sculta replaces Blender for all models (owner)

The owner asked for Sculta instead of Blender because it is lightweight and quick to prototype
with. Blender is not installed and nothing in the project depends on it. `docs/PLAN.md` is the
working plan and was updated everywhere to match; the online document it came from still
describes Blender.

What changed because of it:

- Models are `.sculta` scripts in `art_src/`, built by `tools/build_assets.sh`.
- Sculta has no textures, so colour is stored per face as vertex colours and one Godot
  material reads them. There is no palette texture.
- Sculta has no skeletons, skinning or animation. A Godot build script adds those (decision 6).
- Collision parts use Godot's `_colonly` name ending (decision 7).

### 2. How Sculta is installed (owner)

The owner's answers to Sculta's setup questions:

- **Build:** native Rust build first. If Rust is missing or the build fails, the npm
  (WebAssembly) build is used instead, as the owner asked. Both come from the same commit.
  (Corrected on 11 December 2026.) They made identical files for the test cube and for a
  box, but round shapes (a squashed sphere was tried) differ in the last digits of a few
  numbers, far too small to see. See decision 18.
- **Integrations:** command line, MCP server, and Sculta's skill file.
- **Where the configuration lives:** this repository (`.mcp.json`, `.claude/skills/sculta/`).
- **Unit:** metres.

### 3. Sculta is locked to one commit, not to a version number (agent)

(Corrected on 11 December 2026.) The version tag `v0.4.6` is from before the project was
renamed: it builds a program called `forma`, has no `sculta-cli` package, and has no vertex
colours or pivots. The npm registry package with the same version number is also an older
build. So `tools/setup_sculta.sh` installs exactly commit `739a894`, checks that vertex colours
and pivots work, writes down which commit it installed, and never touches the PATH. Everything
calls Sculta through `tools/sculta.sh`.

### 4. `.mcp.json` starts the server through a launcher script (owner approved)

`.mcp.json` runs `tools/sculta_mcp.sh`, so the MCP server always uses the locked Sculta and
installs it on first use. The owner approved the exact file contents before it was written.

### 5. GUT 9.7.1 is the test framework (agent, from the plan's two options)

The plan allowed GUT or GdUnit4. GUT was chosen because it runs from one command without its
editor plugin. It is copied unchanged into `game/addons/gut/` with its MIT licence, its editor
plugin is left switched off, and both export presets leave it and `game/tests/` out of the
game. It is test code only, not a game asset.

### 6. Characters: Sculta parts, then a Godot build script (agent, from a trial)

A trial showed that characters can be made without Blender:

- One `.sculta` file per character. Each body part is a separate part whose group path gives
  the bone names and whose pivot is the joint.
- A Godot script, run without a window, builds the skeleton, joins the parts into one skinned
  mesh, and writes the animation clips from pose tables in GDScript.
- If 50 skinned zombies are too slow, far zombies are drawn without skeletons, as one
  `MultiMesh` per body part. (The owner's plan named a different fallback; see decision 16.)

The trial code is not in the repository. It is rebuilt properly in Phase 2.

### 7. Collision parts are named `<asset>_colonly`, visible parts `<asset>_mesh` (agent, tested)

(Corrected on 11 December 2026.) Godot reads the ending only from the name of the part that
holds the mesh; putting it on a Sculta group does nothing. A Sculta part name cannot contain a
hyphen, so use the underscore form `_colonly`. If the visible part has the plain asset name,
the collision body ends up with a made-up name and the scene's top node is renamed (for
example `prop_crate_a2`), so the visible part gets the ending `_mesh`.

The plan's `-navmesh` rule was reduced to an option for a related reason: Sculta only builds
closed shapes, so a test box named `_navmesh` gave 12 navigation polygons in Godot 4.8, on the
top, the underside and the sides. Navigation is baked in Godot instead (task 3.2).

### 8. Android minimum API is 24, not 23 (forced by Godot; owner to confirm)

Godot 4.7.2 stops with "Min SDK cannot be lower than 24". Both export presets use 24, the
lowest value that works. This is listed under "Open decisions" in the plan. Godot 4.8 has the
same limit (decision 14).

### 9. Untyped GDScript is an error (agent)

`project.godot` sets `debug/gdscript/warnings/untyped_declaration` to "error", so a variable,
parameter or return value without a type stops the script from loading. (Corrected on
11 December 2026.) By itself that made `tools/run_tests.sh` fail only when a test or the main
scene loaded the script; a script or scene that nothing loaded yet was not caught. Decision 15
closes that gap. Godot does not apply the setting to `addons/`.

### 10. Two export presets (agent)

`Android` builds the app bundle for Google Play and `Android APK` builds the file for the test
phone. The plan's export command uses the name `Android`.

### 11. Jolt physics is switched on by name (agent)

The plan called Jolt "Godot's default". In this project it had to be set in `project.godot`, and
a test now checks it.

### 12. The Phase 0 agent tasks were done in one session (agent; owner can object)

The plan says one task per session. The agent tasks of groups 0.2 and 0.3 are small and depend
on each other (the test script needs a project, the export preset needs a scene), so they were
done together and committed separately. From Phase 1 on, the rule is one task per session.

### 13. In a cloud session the agent commits and pushes (agent)

The plan says to suggest a commit message. A cloud machine is thrown away after the session, so
there the agent commits and pushes to the session's branch. On the owner's computer it commits
only when asked.

### 14. Godot 4.8 replaces Godot 4.7.2 (owner, 11 December 2026)

The owner asked to move to Godot 4.8. The plan had said to wait for the first patch release
and to move on a Git branch. Godot 4.8 stable is out; no 4.8.1 exists yet (the list of
Godot's release tags was checked on 11 December 2026). The owner chose to move now, because
no game code exists yet and little can break.

What was checked on 4.8:

- `tools/run_tests.sh` passes: 34 tests in 4 files, the import and the 60-frame start.
- The things the plan relies on still exist: the `VirtualJoystick` node with its dynamic
  mode, and "Jolt Physics" as a choice for the 3D physics engine.
- Collision parts named `_colonly` still import as static bodies.

What changed because of it:

- `tools/godot_env.sh` expects 4.8, `game/project.godot` names 4.8, and the export templates
  folder is `4.8.stable`.
- Godot's Android build now uses Gradle 8.14.5 (4.7.2 used 8.11.1) and the Android Gradle
  plugin 8.13.2. Minimum API 24, target API 36, build-tools 36.1.0 and Java 17 are unchanged.
  These were read in Godot's source at the tag `4.8-stable`; no Android build has been made.
- When Java and the Android SDK are not found on its first run, Godot 4.8 saves its own two
  folders instead of an empty path (see `docs/VERSIONS.md`).
- The first time the Godot 4.8 editor saves the project settings it removes two lines from
  `project.godot` (`window/handheld/orientation=0` and
  `renderer/rendering_method.mobile="mobile"`), because they equal Godot's defaults. That is
  expected, and the tests still pass afterwards.

The risk of using a release this new is in `docs/RISKS.md`, risk 14.

### 15. A test loads every script, scene and resource (agent)

`game/tests/test_all_scripts_load.gd` loads every `.gd`, `.tscn` and `.tres` file in `game/`,
outside `addons/`, `.godot/` and `android/`. A script with a syntax mistake or a missing
type, and a scene or resource that points at a file that does not exist, now fail
`tools/run_tests.sh` with the file's name, even when nothing in the game uses the file yet.
This is what makes rule 7 enforced (decision 9 alone did not).

Limits: add-ons are not checked. Godot accepts some meaningless lines in a `.tres` file
without any error, so no test can see those. A scene whose script path is wrong but whose
script id (uid) is still right loads normally and is not reported.

### 16. Far-zombie fallback has two steps (agent; the owner should confirm)

The owner's plan said: if lower animation rates are still too slow, bake the animation into a
texture and draw far zombies with one `MultiMesh`. Only the tool for the baker (Blender
Python) had to change when Blender was dropped. The agent also changed the technique, to one
`MultiMesh` per body part posed from the pose tables, because that worked in the character
trial. That was more than the switch needed.

The plan now keeps both, in this order: first one `MultiMesh` per body part; if that is still
too slow, the owner's animation texture, with the baker written as a Godot script. The owner
can reverse the order or drop the first step.

### 17. Additions to the plan that the owner did not write (agent; owner can object)

A review compared the plan with the owner's original. These additions stay, marked "(added)"
in the plan where they are tasks or bullets:

- **A Godot import script** (a new shared script and a new task in group 2.1). Godot 4.8
  gives an imported model a separate material for every part, and the colours come out much
  darker than in Sculta's preview, so something must set the one material and correct the
  colours. The same script swaps in a plain box collision shape where a box fits.
- **Task 0.1 names the SDK licence step**, because only the owner may accept it, and now also
  `git lfs install`.
- **The validator** also checks that a model is one piece and compares face colours with the
  palette. Sculta's strict check does neither.
- **The MCP server note** was restored in a new form. The owner's note said the Blender
  server runs generated code. Sculta's server runs no code, but it can write and overwrite
  model and picture files in any folder. Starting it with `--root` would limit it to this
  repository; that changes `.mcp.json`, which the owner approved word for word (decision 4),
  so it waits for the owner.

Decided on 11 December 2026, see decision 21. Before that it was open where the validator and the preview script live and what they are written
in. The owner's plan named `validate.py` and `preview.py`; there is no Python now. Decide and
record it here before task 2.1.

### 18. Model files are committed from one kind of Sculta build only (agent, tested)

The Rust build and the npm build of the locked commit were compared. A box with vertex
colours gave the same file byte for byte. A squashed sphere gave files that differ in a few
bytes. So a model rebuilt with the other build can show up as changed in Git although nothing
visible changed. Rule: commit files in `art_out/` from the Rust build. If a machine has only
the npm build, say so in the devlog entry.

### 19. The owner's answers of 11 December 2026 (owner)

- **Oldest Android version: API 29 (Android 10).** Both export presets now say 29. This
  replaces decision 8. Godot 4.8 expects 29 for the Mobile renderer, so no phone uses the
  OpenGL renderer because of its Android version.
- **Far zombies:** the order in decision 16 stands. First one `MultiMesh` per body part,
  then the animation texture.
- **Package name: `com.davidson.game.one`.** Set in both export presets. Google Play never
  lets it change after the first upload.
- **Sculta MCP server:** `.mcp.json` now passes `--root` with the repository folder, so the
  server can read and write only inside this repository. This replaces the exact text
  approved in decision 4.
- **Totals in the plan:** recounted at the owner's request. The inventory holds about 57
  models and kit pieces, not roughly 85, and comes to about 740 actions, not about 1,300
  (57 models at 9 steps, 13 animations at 8, 30 sounds at 4). Buildings are counted at the
  top of their range (10) and props as 29, which is what the list names.

The validator and preview script question was settled later the same day (decision 21).

### 20. An asset catalogue page with `<model-viewer>` (owner, 11 December 2026)

The owner wants to see every asset, every time, and how many revisions each one went
through. Phase 2 (group 2.1) gets a new task: `tools/build_assets.sh` writes one HTML page
that lists every asset with its picture, triangle count, and revision count and dates from
Git. Google's `<model-viewer>` (Apache 2.0) lets each model be turned in the browser.

The owner approved `<model-viewer>`. It is a viewing tool, not a Godot plugin and not a game
asset, so rules 12 and 14 are not touched: nothing from it ships in the game. Two things to
settle when the task is built: the exact viewer version (to be locked in `docs/VERSIONS.md`),
and whether its file is kept in the repository or loaded from the internet. Self-hosted
asset libraries (Modelibr, Manyfold) were looked at and judged too heavy for one person.

Nothing is built now: there are no assets before Phase 2.

### 21. Where the validator and the preview script live (owner approved the agent's recommendation, 11 December 2026)

The owner's plan named `validate.py` and `preview.py`, written in Blender's Python. There is
no Python now.

- **Validator:** a shell script, `tools/validate_asset.sh`. It reads the report Sculta writes
  for each model, and `tools/build_assets.sh` runs it on every build.
- **Preview:** no separate script for single models, because `tools/build_assets.sh` already
  makes a picture of each one with Sculta's renderer. A small Godot script in `tools/` makes
  the contact sheets from the game camera; it needs a screen or a virtual display.

Both are written in Phase 2, group 2.1. Nothing is built now.

### 22. Play account and testers moved from Phase 0 to Phase 5 (owner, 11 December 2026)

The owner does not want to open the Play account or recruit testers yet. Until release the
owner and the agent test the game themselves. Group 0.4 moved to the start of Phase 5, so it
no longer blocks Phase 1. The cost: Google checks a new account and then wants 12 testers
for 14 days, so Phase 5 takes at least three weeks longer unless these tasks start during
Phase 4.

### 23. Android builds are made on the cloud machine (owner, 11 December 2026)

The owner wants to develop without a PC for now. The owner accepted the Android SDK licence
terms and asked the agent to install the SDK and Godot's export templates on the cloud
machine. The agent builds the debug `.apk` there with `tools/export_android.sh debug` and
sends the file to the owner, who installs it on the phone by hand.

Limits: the agent cannot see the phone or its error log, and the Godot editor is not
available to the owner. The upload keystore for Play (Phase 5) must not live only on a
cloud machine; that still needs a safe place of the owner's.

Others build Godot games the same way: a machine without a screen runs
`godot --headless --export-debug`, usually inside a ready-made container such as
`barichello/godot-ci`, started by GitHub Actions or GitLab CI on every push.

### 24. A web test build on GitHub Pages (owner, 11 December 2026)

The owner wants a quick way to look at the game without installing an APK each time.
`tools/export_web.sh` builds the game for the browser, and `.github/workflows/web.yml`
publishes the copy on `main` to GitHub Pages.

- It is for controls, rules, menus and general feel. Godot always uses the Compatibility
  (OpenGL) renderer on the web, so frame rate, horde size and exact looks are judged only
  with the APK.
- The build has no threads, because GitHub Pages cannot send the headers a threaded build
  needs.
- The page is public: anyone with the link can play the current build. The repository
  itself is also public today, although task 0.2 asks for a private remote. The owner decides
  whether that stays.
- The agent can only push to its session branch, and cannot change repository settings. So
  the owner switches Pages on and merges into `main`.

### 25. The agent keeps `main` up to date after each task (owner, 11 December 2026)

After each finished task the agent pushes the same commits to `main` as well as to its
session branch. The web test page is rebuilt from `main`, so it always shows the latest
finished work. Only fast-forward pushes: if `main` has moved in another way, the agent stops
and asks.

### 26. Reviews happen at milestones; the agent steers in between (owner, 11 December 2026)

The owner does not want to check every task. The plan has a new section, "Milestones and
reviews", with eleven milestones (M0 to M10) built from the existing task groups. Inside a
milestone the agent works task after task; at a milestone it hands over a test build and a
review list. The agent may run one milestone ahead of the last review, but never past the
two performance gates (M2, M5) without a passed review.

This replaces the earlier reading of "a phase starts only when the previous phase's check
is true": the check is now made at the milestone review. The 19 rules are unchanged.

### 27. Art direction from the owner's references (owner, 11 December 2026)

The owner sent three reference pictures and named the game Project Winter as the reference
for the camera angle and the look of characters, world and environments. The direction is
written down in `docs/ART_DIRECTION.md`. The references guide style only: all designs stay
our own, and nothing from that game or from asset packs is copied (rules 14 and 16). The
follow camera was changed at once to the high, narrow-angle view; the rest applies from
Phase 2.

### 28. The owner tests in the browser; an APK only on request (owner, 11 December 2026)

The owner tests mostly on the web page. The agent no longer builds and sends an `.apk` with
every change, only when the owner asks. The web page says nothing about performance, so for
the two performance gates (M2, M5) the agent will ask whether to build one.

### 29. The game is about escaping the horde and cutting it down; axe first, no gun yet (owner, 11 December 2026)

The owner wants the play to be mostly running from the zombies and killing them, in the
spirit of Days Gone: a pack that keeps coming, a player who is nearly always moving. The
plan already takes its mood from that game and copies none of its names, characters or
designs; that stays so.

For now the player has no gun. The weapon is a long lumberjack axe: one blow kills an
ordinary zombie, with a wide arc, a 2.4 metre reach and a short pause between swings. The
pistol code stays in the project, switched off by `pistol_enabled` in the balance resource;
while it is off, no ammunition is placed and its display line and buttons are hidden. The
plan's scope line "one pistol, one melee attack" is therefore on hold, not dropped.

The owner will judge the feel once real models exist, so milestone M3 counts as reviewed and
the asset pipeline (M4) starts.

### 30. Characters are posed as rigid parts, with no skeleton node (agent, 11 December 2026)

The plan built a `Skeleton3D` with every vertex bound whole to one bone, and kept "one
`MultiMesh` per body part, posed from the pose tables" as the fallback for far zombies. The
agent uses the fallback for every zombie, from the start:

- A part that is bound whole to one bone looks exactly the same as a rigid part that is
  moved with that bone. So nothing is lost in looks.
- The whole horde costs eleven draw calls (one per body part) and no skeletons, animation
  players or animation trees. The trial in Phase 0 measured 81 draw calls this way against
  221 with skinned zombies.
- The poses are cut into frames once at the start (24 for the shamble, 16 for the attack);
  while playing, a zombie only looks up its frame.

What this changes in the plan: there is no `AnimationTree` for zombies; the horde's view
picks the clip itself (the attack while a zombie strikes, otherwise the shamble, faster for
faster zombies). Pose tables are JSON files in `art_src/anim/`, copied into the game by the
build. The player character (group 3.1) can use the same rig. The owner can ask for the
skeleton route instead; the model and the pose tables would not change.

### 31. Modular characters on a real skeleton, in the style of the owner's reference (owner, 11 December 2026)

The owner showed a picture of low-poly townspeople (reference only, nothing copied) and a
write-up of a "procedural modular character system", and decided: "Build the modular system
on the skeleton first and i want this style." The agent had recommended keeping the rigid
part rig of decision 30 for the horde, because a skeleton per zombie costs far more draw
calls, and offered a measurement. The owner chose the skeleton route first.

What was built (`docs/CHARACTERS.md`): one part kit, a 15-bone `Skeleton3D` with
`BoneAttachment3D` holders, one shared animation library made from the existing pose tables,
archetypes as data, and a seeded generator. Five archetypes: farmer, policeman, shopkeeper,
office worker, resident.

What it does not replace yet: the game still draws the box zombies of decision 30 by
default. A debug button swaps the horde to modular characters so the owner can measure both
on the phone. The player is still the box figure. Version 1's scope said "one zombie type
with two colour and shape variants"; five archetypes go beyond that on the owner's word.

### 32. Platforms: phones first at 60 frames per second; PC and macOS on itch.io with the same assets (owner, 12 December 2026)

Mobile is the primary target, and **60 frames per second on phones is the hard floor** (the
plan's gates asked for 30). The game will also be released on itch.io for PC and macOS with
the same assets and higher settings at run time: resolution scale, shadows, distance fog and
post-processing. So the assets are built once for the phone, and everything that costs more
is a setting, not a second set of models.

### 33. The look: raise it with baked shading; keep the rules (owner, 12 December 2026)

After the report in `docs/RESEARCH_NOTES.md` the owner decided:

- Keep: Sculta only, no textures (vertex colours), rigid-part characters, strict batching.
- Trial first, beside the current models, before anything in the game changes: baked
  shading in corners and at bases, a fade towards the ground at the foot, softened edges
  with weighted normals; and a black-silhouette check in the catalogue. Keep the triangle
  cost tight.
- Sizes and variety must come from programs, not from hand-built variants: parameterised
  Sculta scripts, seeded generators, and a 27-slice shader where it fits, for houses,
  fences, crates, rocks and trees, while staying friendly to batching.
- Make this game look polished first; keep the asset rules, generators and validator clean
  enough to reuse on later projects.


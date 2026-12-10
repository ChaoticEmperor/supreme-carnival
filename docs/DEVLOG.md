# Development log

One dated entry per finished task, newest last. Each entry says what was done, how the owner
can test it, and what is still open. The agent reads the last three entries at the start of
every session.

---

## 11 December 2026: Sculta set up in place of Blender

**Task:** owner's request, outside the plan's checklist (it changes task group 0.1).

**What was done**

- Sculta 0.4.6 (commit `739a894`) replaces Blender for every model. `docs/PLAN.md` was updated
  throughout; `docs/DECISIONS.md` records why.
- `tools/setup_sculta.sh` installs Sculta into the ignored folder `.tools/`: a Rust build
  first, the npm build if Rust is missing or fails. `tools/sculta.sh` is the one way to start
  it, and `tools/sculta_mcp.sh` starts its MCP server (set up in `.mcp.json`).
- Sculta's skill file is in `.claude/skills/sculta/SKILL.md`.
- Sculta's own setup check passed here: version printed, a test part built as a closed solid,
  and model, picture and drawing files written.

**How to test**

1. In a terminal in the repository folder, run `tools/sculta.sh --version`.
   Expected: `sculta 0.4.6` (the first run installs Sculta and takes about 2 minutes with Rust).
2. Open Claude Code in this folder and approve the `sculta` MCP server when asked.
3. Ask Claude: "Build a 1 metre cube with Sculta and tell me its triangle count."
   Expected: 12 triangles.

**Still open:** the three steps above are the owner's part of task group 0.1.

**Suggested commit message:** `Add Sculta setup, launchers, MCP config and skill file`

---

## 11 December 2026: Task group 0.2, repository and agent files

**Tasks:** every \[A\] task in group 0.2.

**What was done**

- Folder layout from "Technical setup" in the plan.
- `.gitignore` (with `.godot/`, `build/`, `.tools/`, keystores) and `.gitattributes` (Git LFS
  for `.png`, `.wav`, `.ogg`, `.glb`; files inside `game/addons/` stay ordinary files).
- `CLAUDE.md`, written from "Rules for the agent". The owner should read it once.
- `docs/SCOPE_V1.md` (copied from "The game"), `docs/PARKING_LOT.md`, `docs/DECISIONS.md`,
  `docs/RISKS.md`, `docs/VERSIONS.md`, and this log.
- `tools/run_tests.sh`: imports the project, runs every test, starts the game for 60 frames,
  and fails if any step prints an error.
- `tools/build_assets.sh`: installs Sculta if needed, builds a 1 metre test cube and checks it
  ten ways, then builds every generator in `art_src/` (none exist yet).
- `tools/export_android.sh`: `check`, `debug` and `release`. It checks for Godot, the export
  templates, Java and the Android SDK, and says in plain words what is missing.
- A minimal Godot project in `game/` with the GUT test framework, so that the test script has
  something to run.

**How to test**

1. Make a fresh copy: `git clone <your repository address> fresh && cd fresh`
2. If Godot is not on the PATH as `godot`, point to it:
   `export GODOT_BIN="/full/path/to/Godot_v4.7.2-stable_..."`
3. Run `tools/build_assets.sh`. Expected last line: `Asset build finished without errors.`
4. Run `tools/run_tests.sh`. Expected last line: `RESULT: ALL CHECKS PASSED`

**Result here:** both passed on Linux in a fresh clone of the pushed commits, with a Godot
that had never been started before and no manual steps. Sculta was built in the Rust mode; the
npm mode passed in a separate run. So the group's "done when" check is true on the agent's
machine, and its four \[A\] tasks are ticked. The `CLAUDE.md` task stays unticked until the
owner has read the file. Nothing has been run on Windows or macOS.

**Still open (owner):** read and approve `CLAUDE.md`; confirm the remote repository is private
and set up the weekly off-site backup.

**Suggested commit message:** `Add repository layout, agent instructions, docs and tool scripts`

---

## 11 December 2026: Task group 0.3, Android export preset and phone test scene

**Tasks:** "Create the Android export preset" and the \[A\] half of "Export an empty 3D scene
with a frame-rate label".

**What was done**

- `game/export_presets.cfg` with two presets: `Android` (app bundle for Play) and
  `Android APK` (for the test phone). Gradle build on, arm64-v8a only, target API 36,
  minimum API 24, no signing data in the file.
- `game/project.godot`: Mobile renderer, landscape, Jolt physics, 1280 by 720 base screen.
- `game/scenes/maps/phone_test.tscn` with `game/scripts/maps/phone_test.gd`: an empty 3D
  scene with a camera at the plan's 55 degree angle and a frame-rate label that stays clear
  of notches and rounded corners.
- 21 tests guard the scene and the settings above.

**What could not be done here**

- No `.apk` or `.aab` was built. Installing the Android SDK means accepting Google's licence,
  and that step was not allowed on the agent's machine. The owner has to do it (task 0.1).
- Godot refuses minimum API 23, so the presets use 24. See "Open decisions" in the plan.
- The Mobile renderer could not be seen running here (no graphics driver for it).

**How to test**

1. Run `tools/run_tests.sh`. Expected: `21 tests in 2 files, all passed`.
2. Open `game/` in Godot 4.7.2 and press F5. Expected: a grey empty scene with white text
   `FPS: 60 (16.7 ms)` or similar at the top left.
3. After the Android tools are installed (task 0.1): run `tools/export_android.sh check`, fix
   whatever it lists, then run `tools/export_android.sh debug`.
4. With the phone connected: `adb install -r build/game-debug.apk`, then start the game.
   Expected: the label shows the phone display's full frame rate (60, 90 or 120).

**Still open:** steps 3 and 4 need the owner, the Android tools and the phone. The tasks stay
unticked until the group's "done when" check (the scene runs on the phone) is true.

**Suggested commit message:** `Add Godot project, phone test scene and Android export presets`

---

## 11 December 2026: Trial, characters without Blender

**Task:** not in the checklist. A short trial to find out whether the plan's character and
animation approach still works with Sculta, before Phase 2 depends on it.

**What was found** (trial code was thrown away; nothing from it is in the repository)

- Works: a zombie built in Sculta as separate parts imports into Godot with its part hierarchy
  and joint positions.
- Works: a Godot script, run without a window, built a 15-bone skeleton, one skinned mesh, and
  two clips (`shamble_loop`, looping, and `attack`) from pose tables.
- Works: 50 zombies drawn as one `MultiMesh` per body part, with far fewer draw calls than 50
  skinned zombies (81 against 221 with shadows).
- Works: Godot can save a picture from the game camera without a screen, which the animation
  contact sheets need.
- Watch out: vertex colours looked too dark until converted, a `_colonly` collision part must
  be named with an underscore, and Sculta's `add` operation drops vertex colours.

The plan's "Asset pipeline" and "Hard problems" sections were updated with these results, and
`docs/RISKS.md` lists what is still unproven. All numbers come from the Compatibility
renderer on a machine without a graphics card.

**How to test:** nothing to test yet. Phase 2 rebuilds this properly.

**Suggested commit message:** none (documentation only; included in the commits above).

---

## Where the project stands after this session

Phase 0 is **not** finished, so Phase 1 must not start. Still open, all for the owner:

- **0.1** Install the tools on your own computer, approve the Sculta MCP server, and check the
  versions.
- **0.2** Read `CLAUDE.md`; confirm the remote is private; set up the weekly backup.
- **0.3** Get the test phone, install the Android tools, create the upload keystore, build the
  `.apk` and run it on the phone.
- **0.4** Open the Play developer account, recruit 15 to 20 testers, choose a working title.

# Development log

One dated entry per finished task, newest last. Each entry says what was done, how the owner
can test it, and what is still open. The agent reads the last three entries at the start of
every session.

Older entries are not rewritten. Where a review found a statement that was wrong, the
statement is fixed in place and marked "(corrected 11 December 2026)". The test steps in the
last entry are the ones to use now.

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
3. Ask Claude: "Use the sculta MCP server to build a 1 metre cube and paste the server's
   reply." Expected: a line containing `V=8 F=6 WT=ok` (8 corners, 6 faces, a closed solid).
   (corrected 11 December 2026) The step used to expect "12 triangles", but the server never reports a triangle count.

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
  and fails if the import or the start prints an error, if a test fails, or if a test file
  does not load. (corrected 11 December 2026) At the time an error printed during the test step but outside
  a test did not fail the run. Since the review fixes it does (see the last entry).
- `tools/build_assets.sh`: installs Sculta if needed, builds a 1 metre test cube and checks it
  ten ways, then builds every generator in `art_src/` (none exist yet).
- `tools/export_android.sh`: `check`, `debug` and `release`. It checks for Godot, the export
  templates, Java and the Android SDK, and says in plain words what is missing.
- A minimal Godot project in `game/` with the GUT test framework, so that the test script has
  something to run.

**How to test**

1. Make a fresh copy of the work branch (corrected 11 December 2026):
   `git clone --branch claude/kind-dijkstra-rczcki <your repository address> fresh && cd fresh`
   (once this branch is merged into `main`, leave out `--branch claude/kind-dijkstra-rczcki`).
   A plain clone gives `main`, which holds only the first commit.
2. If Godot is not on the PATH as `godot`, point to it (Godot 4.8 since the last entry):
   `export GODOT_BIN="/full/path/to/Godot_v4.8-stable_..."`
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
  scene with a camera at the plan's 55 degree angle and a frame-rate label that is placed
  inside the phone's safe area, so it should stay clear of notches and rounded corners (not
  yet seen on a phone) (corrected 11 December 2026).
- 21 tests guard the scene and the settings above (34 since the last entry).

**What could not be done here**

- No `.apk` or `.aab` was built. Installing the Android SDK means accepting Google's licence,
  and that step was not allowed on the agent's machine. The owner has to do it (task 0.1).
- Godot refuses minimum API 23, so the presets use 24. See "Open decisions" in the plan.
- The Mobile renderer could not be seen running here (no graphics driver for it).

**How to test**

1. Run `tools/run_tests.sh`. Expected at the time: `21 tests in 2 files, all passed`. Now:
   `34 tests in 4 files, all passed`.
2. Open `game/` in Godot (4.7.2 at the time, 4.8 now) and press F5. Expected: a grey empty
   scene with white text `FPS: 60  (16.7 ms)` or similar at the top left, with two spaces
   before the bracket (corrected 11 December 2026). Since the last entry there is a second line that names
   the renderer.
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
- Works (corrected 11 December 2026): Godot can save a picture from the game camera on a machine with no
  monitor, but only through a virtual display (`xvfb-run`, Linux only). Here that also meant
  the OpenGL renderer. With `--headless` it saves nothing. On Windows or macOS a Godot window
  opens for a moment. The animation contact sheets need this.
- Watch out (corrected 11 December 2026): vertex colours looked too dark until converted, a `_colonly`
  collision part must carry the ending on the part's own name, not on a group, and Sculta's
  `add`, `cut`, `bevel` and other shape-changing operations drop vertex colours.

(Corrected 11 December 2026.) The plan's "Asset pipeline" and "Hard problems" sections were updated with
the collision naming and the character approach. The two colour problems were recorded only in
`docs/RISKS.md` (risks 4 and 7) until the review; the plan now points to them. All numbers come
from the Compatibility renderer on a machine without a graphics card. The draw-call numbers
are for whole test scenes (50 zombies plus 3 more, a crate and the ground).

**How to test:** nothing to test yet. Phase 2 rebuilds this properly.

**Suggested commit message:** none (documentation only; included in the commits above).

---

## 11 December 2026: Review fixes and move to Godot 4.8

**Task:** not in the checklist. The owner asked to move from Godot 4.7.2 to Godot 4.8. At the
same time a review of the Phase 0 work (five reviewers, three of them checked by a second
reviewer) produced a list of problems, and those were fixed. No plan task was ticked.

**What was done**

Godot 4.8

- The project now expects Godot 4.8 stable (`4.8.stable.official.6b1d9928d`).
  `tools/godot_env.sh`, `game/project.godot` and every document name it. There is no 4.8.1
  yet. The reasons and what was checked are in `docs/DECISIONS.md`, decision 14.
- For Android, Godot 4.8 wants the same SDK parts as before and a newer Gradle, which it
  downloads itself. It looks for Java and the SDK in its own two folders unless told
  otherwise. The details are in `docs/VERSIONS.md`.

The game and its tests (34 tests in 4 files; there were 21 in 2)

- The frame-rate label now measures with the real clock, so it is right at low frame rates
  and when game time is slowed down or sped up.
- The label has a second line that names the renderer, for example
  `Renderer: mobile (vulkan)`.
- A new test loads every script, scene and resource file of the game, so a broken or untyped
  script fails the checks even when nothing uses it yet (`docs/DECISIONS.md`, decision 15).
- More tests for the screen settings, the camera, the label and the export presets.

The scripts in `tools/`

- `tools/run_tests.sh` now also fails when an asset cannot be imported (on every run, not only
  the first), when a file in `game/tests/` holds tests but its name does not start with
  `test_`, when a test is marked as not finished, and when Godot prints an error during the
  tests that no test expected. Its messages say what went wrong in each case.
- `tools/build_assets.sh <name>` builds one model, for example
  `tools/build_assets.sh prop_crate_a`. Only one asset build can run at a time in one folder.
  A note is printed for a model in `art_out/` whose generator is gone.
- `tools/setup_sculta.sh` writes down which Sculta commit it installed and installs again by
  itself when the locked commit changes.
- `tools/export_android.sh` knows Godot 4.8's folders, lists each missing part of the Android
  SDK, and refuses a release build while the package name is still the placeholder.
- `tools/run_tests.sh`, `tools/build_assets.sh` and `tools/setup_sculta.sh` explain themselves
  with `--help`.
- `.gitignore` ignores only the top-level `build/` folder, so a game folder named `build`
  would still be tracked.

The documents

- `docs/PLAN.md`: Godot 4.8 throughout. Owner text that had been dropped without need is back
  (the navigation-mesh name ending, the safety note on the MCP server, "heightmap", the
  animation-texture fallback for far zombies). Statements that were wrong when tried are
  corrected (what Sculta's strict check covers, pictures from Godot need a screen or a virtual
  one, the command for building one model). Two additions are marked "(added)": the Godot
  import script and its task in group 2.1.
- `docs/DECISIONS.md`: decisions 2, 3, 7 and 9 corrected; decisions 14 to 18 are new.
- `docs/RISKS.md`: risks 2, 4, 7, 8, 9, 10, 11 and 13 corrected; risks 14 to 17 are new.
- `docs/VERSIONS.md`, `CLAUDE.md`, `README.md` and the two notes in `art_src/` updated to match.
- Older entries of this log: wrong statements corrected and marked.

**How to test**

1. Install Godot 4.8 stable (Standard build). On each computer, once: `git lfs install`.
2. Make a fresh copy of the work branch:
   `git clone --branch claude/kind-dijkstra-rczcki <your repository address> fresh && cd fresh`
3. If Godot is not on the PATH as `godot`, point to it:
   `export GODOT_BIN="/full/path/to/Godot_v4.8-stable_..."`
4. Run `tools/build_assets.sh`. Expected last line: `Asset build finished without errors.`
   (The first run installs Sculta: about 2 minutes with Rust. Cargo's warnings about the PATH
   and `--locked` can be ignored; the script says so.)
5. Run `tools/run_tests.sh`. Expected: the first line names
   `Godot 4.8.stable.official.6b1d9928d`, the test line says
   `(34 tests in 4 files, all passed)`, and the last line is `RESULT: ALL CHECKS PASSED`.
6. Open `game/` in Godot 4.8 and press F5. Expected: a grey empty scene with two lines of
   white text at the top left, `FPS: 60  (16.7 ms)` or similar, and under it
   `Renderer: mobile (vulkan)`. On a computer without Vulkan the second line reads
   `Renderer: gl_compatibility (opengl3)`; that is normal there.
   Note: when the editor saves the project it may remove two lines from `game/project.godot`
   (`window/handheld/orientation=0` and `renderer/rendering_method.mobile="mobile"`). That is
   expected and the tests still pass.
7. Run `tools/export_android.sh check`. Expected: a list with `OK` and `MISSING` lines that
   names the folder Godot looks in for the Android SDK, and a `NOTE` that the package name is
   still the placeholder.
8. Later, on the phone (task 0.3): the second line of the label must read
   `Renderer: mobile (vulkan)`. If it reads `Renderer: gl_compatibility (opengl3)`, Godot fell
   back to OpenGL and the Mobile renderer was not measured.

**Result here:** steps 4 and 5 passed on Linux with Godot 4.8, in a private copy of the working
folder. Step 6 was seen only on a virtual screen with the OpenGL renderer. Steps 1 to 3 as
written (a fresh clone) can only be done after these changes are pushed.

**What could not be tested**

- macOS, Windows (Git Bash) and the old Bash on macOS. The scripts were written to avoid what
  those lack, but they were run on Linux only.
- A real Android build, the Mobile renderer on Vulkan, and a phone.
- The Godot 4.8 editor itself (only the command line was used), including its Android SDK
  Manager.
- Installing Sculta from a different commit than the locked one.

**Still open**

- The preview picture of a model shows its collision part too, and a collision box hides the
  model. This is a Phase 2 task for the preview script (`docs/RISKS.md`, risk 15).
- `.mcp.json` was not changed. Limiting the Sculta MCP server to this repository needs the
  owner's approval (`docs/DECISIONS.md`, decision 17).
- `tools/run_tests.sh` does not yet recognise a Git LFS pointer file (`docs/RISKS.md`, risk 8).

**Questions for the owner**

1. **Oldest Android version: 24 or 29?** Godot 4.8 builds for 24, but phones on Android 7 to 9
   would run the OpenGL renderer, not the Mobile one, and Godot gives no warning. See "Open
   decisions" in the plan.
2. **Far zombies:** the plan now tries one `MultiMesh` per body part first and your animation
   texture second. Is that order right? (`docs/DECISIONS.md`, decision 16.)
3. **The additions** listed in decision 17: the Godot import script, and where the validator
   and the preview script should live now that there is no Python.
4. **Your totals in the plan do not add up.** They are your words and were not changed. The
   props row lists 29 items against "about 25". The inventory table adds up to about 57
   models and kit pieces against "roughly 85". And 85 models at 9 steps, 13 animations at 8
   and 30 sounds at 4 come to 989 actions, against "about 1,300". Tell the agent if the
   estimate should be corrected.
5. **`.mcp.json`:** may the agent add `--root` so the Sculta MCP server can only write inside
   this repository?

**Suggested commit message:** `Move to Godot 4.8 and apply the Phase 0 review fixes (34 tests, tool scripts, documents)`

---

## 11 December 2026: The owner's answers applied

**What was done**

- Minimum Android version set to API 29 (Android 10) in both export presets.
- Package name set to `com.davidson.game.one` in both export presets. A test now pins both
  values.
- `.mcp.json` starts the Sculta MCP server with `--root`, so it can read and write only
  inside this repository. Tried by hand: a write outside the repository is refused with
  "outside the allowed --root folder(s)".
- The plan's totals were recounted: about 57 models and kit pieces and about 740 actions.
- The far-zombie order is confirmed (decision 16). All answers are recorded in decision 19.

**How to test**

1. `tools/run_tests.sh` ends with `RESULT: ALL CHECKS PASSED` (34 tests).
2. `tools/export_android.sh check` no longer prints a note about a placeholder package name.
3. In Claude Code, approve the Sculta MCP server again when asked: its start command changed.

**Still open**

- Where the validator and the preview script live (decision 17), before task 2.1.
- Questions 1, 2, 4, 5 and the package name in the entry above are answered.

**Suggested commit message:** `Apply the owner's decisions: API 29, package name, MCP root, recounted totals`

---

## 11 December 2026: Asset catalogue added to the plan

**What was done:** the owner asked to see all assets and their revisions at any time. The
plan has a new Phase 2 task and a new shared-script bullet for an asset catalogue page with
`<model-viewer>` (decision 20). Nothing was built; there are no assets yet.

**How to test:** read the "(added)" asset catalogue lines in `docs/PLAN.md`, under "Shared
scripts" and group 2.1.

**Suggested commit message:** `Plan: add an asset catalogue page with model-viewer to Phase 2`

---

## 11 December 2026: Validator and preview script placement decided

**What was done:** the owner approved the recommendation. The validator will be
`tools/validate_asset.sh`; single-model pictures stay in `tools/build_assets.sh`; a small
Godot script makes the contact sheets (decision 21). The plan's two bullets and the 2.1 task
name these. Nothing was built.

**How to test:** read decision 21 in `docs/DECISIONS.md`.

**Suggested commit message:** `Plan: record where the validator and preview script live`

---

## 11 December 2026: Play account and testers moved to Phase 5

**What was done:** at the owner's request, group 0.4 (Play account, testers, working title)
moved to the start of Phase 5 (decision 22). Phase 0 now ends when groups 0.1 to 0.3 are done.

**How to test:** read the Phase 0 and Phase 5 checklists in `docs/PLAN.md`.

**Suggested commit message:** `Plan: move the Play account and testers to Phase 5`

---

## 11 December 2026: First Android build (task 0.3, agent part)

**What was done**

- The owner accepted the Android SDK licence. Installed on the cloud machine: the SDK
  (platform-tools, build-tools 36.1.0, platform android-36) and the Android files of Godot's
  4.8 export templates. Godot's Android SDK path was set in its editor settings.
- `tools/export_android.sh debug` built `build/game-debug.apk` on the first try, in 1 minute
  30 seconds, with Java 21. The file is 74 MB.
- Checked with the SDK's own tools: package `com.davidson.game.one`, version 1.0.0, minimum
  API 29, target API 36, arm64-v8a only, landscape, signed with Godot's debug key (signature
  verifies). The tests and the GUT add-on are not inside it.
- The file was sent to the owner in the chat. It is not in the repository (`*.apk` is ignored).

**How to test (owner, needs the phone)**

1. Download `zombie-game-debug.apk` from the chat onto the phone.
2. Open it. Android asks to allow installing from this source; allow it, then install.
3. Start "Untitled Zombie Game". Expected: a grey empty scene in landscape with two lines of
   text at the top left, such as `FPS: 60  (16.7 ms)` and `Renderer: mobile (vulkan)`.
4. Tell the agent both lines exactly, and whether the text is clear of the notch and corners.

**Still open**

- Nobody has run the build on a phone, so group 0.3 is not done and its tasks stay unticked.
- The release build (`.aab`) needs the owner's upload keystore; untested.
- The cloud environment's setup script now installs the Android tools at session start. It
  was run by hand from a clean state (about four minutes, and an APK built afterwards), but
  it has not yet run in a fresh session.

**Suggested commit message:** `Record the first Android debug build on the cloud machine`

---

## 11 December 2026: Web test build

**What was done**

- New "Web" export preset, `tools/export_web.sh`, and three tests for the preset (37 tests).
- Built headlessly with Godot 4.8 and opened in a headless Chromium at a phone-like
  landscape size: the grey scene and both label lines show (`Renderer: gl_compatibility
  (opengl3)`), with no page errors.
- `.github/workflows/web.yml` builds the copy on `main` and publishes it to GitHub Pages. It
  has never run: it starts only on `main` or by hand, and Pages is not switched on yet.

**How to test (owner)**

1. On GitHub: Settings, Pages, Source: "GitHub Actions".
2. Merge the branch `claude/kind-dijkstra-rczcki` into `main` (the agent can open a pull
   request if asked).
3. Wait for the "Web test build" run in the Actions tab, then open
   `https://chaoticemperor.github.io/supreme-carnival/` on the phone. Expected: the grey scene
   with the two label lines.

**Still open**

- Update, same day: the owner switched Pages on and the work was merged into `main`. The
  workflow run succeeded, and the page at `https://chaoticemperor.github.io/supreme-carnival/`
  was opened in a headless browser: the scene and both label lines show. Not yet seen on
  the phone's own browser.
- The repository is public although the plan asks for a private remote (risk 18).

**Suggested commit message:** `Add a web test build: preset, export script, tests and a GitHub Pages workflow`

---

## 11 December 2026: Group 0.1 check on the cloud machine

**What was done:** the owner develops without a PC for now (decision 23), so the cloud
machine is the development machine. Group 0.1's check is true there: Godot prints
`4.8.stable.official.6b1d9928d`, `tools/sculta.sh --version` prints `sculta 0.4.6`, and Claude
made a 1 metre cube through the Sculta MCP server and listed it (`cube: V=8 F=6 WT=ok`).
The \[H\] boxes of 0.1 stay unticked: they describe the owner's own computer.

**Phase 0 gate:** the only check still false is 0.3, "the empty scene runs on the phone".
The APK and the web page are ready; the owner has to try them on the phone. Phase 1 starts
after that.

**Suggested commit message:** `Record the 0.1 check on the cloud machine and the main-branch rule`

---

## 11 December 2026: Milestones

**What was done:** the plan has a "Milestones and reviews" section (decision 26) and
`CLAUDE.md` tells the agent to work that way. The agent also keeps `main` up to date after
each task (decision 25).

**Milestone M0 hand-over (Tools ready).** For the owner to try:

1. Install `zombie-game-debug.apk` (sent in the chat) on the phone and start it. Report both
   label lines and whether the text is clear of the notch.
2. Open `https://chaoticemperor.github.io/supreme-carnival/` in the phone's browser. Report
   whether it loads and fills the screen in landscape.

The agent goes on with milestone M1 (groups 1.1 and 1.2) meanwhile, and stops there.

**Suggested commit message:** `Plan: add milestones and milestone reviews`

---

## 11 December 2026: Group 1.1, player and camera (agent tasks)

**What was done**

- `Player` scene: a `CharacterBody3D` with a capsule and a grey placeholder body, built in
  code. Speed, acceleration, gravity and turn speed are exported numbers.
- Input actions (move, aim, fire, melee, reload, heal, pause) for keyboard, mouse and
  gamepad, registered in code by the autoload `InputSetup`.
- Follow camera: angled top-down, smooth, with a `shake()` function.
- Touch controls: Godot's `VirtualJoystick` in dynamic mode on the left half; FIRE, HIT,
  LOAD and HEAL buttons on the right. They show only on touch devices. The buttons do
  nothing yet; combat is group 1.2.
- Grey test arena, 100 by 100 metres, with walls and 60 box obstacles from a fixed seed. It
  is now the main scene. The Phase 0 label scene is still in the project.
- 29 new tests (66 in all). Checked in a headless browser with a simulated finger: the
  joystick appears under the touch and the player runs and stops at an obstacle.

**How to test (at the M1 review)**

1. Open the web page on the phone, or install the newest `.apk`.
2. Put a thumb anywhere on the left half and drag: the capsule runs that way, the camera
   follows, and obstacles and walls stop it.
3. On a computer: W, A, S, D or the arrow keys, or a gamepad's left stick.

**Still open:** the feel of the controls on a real phone (speed, camera distance, button
sizes are all numbers that can be changed). Tasks stay unticked until the M1 review.

**Suggested commit message:** `Add the player, input actions, follow camera, touch controls and the grey test arena`

---

## 11 December 2026: Group 1.2, combat (agent tasks), and the M1 hand-over

**What was done**

- `HealthComponent` with `damaged`, `healed` and `died` signals, used by the player and the
  zombie.
- Hitscan pistol: 12 rounds, 48 spare, 1.4 second reload, a short white shot line. It
  reloads by itself when fired empty.
- Aim assist: the nearest zombie that can be seen, inside a 30 degree cone and 15 metres.
  Walls block it. It has an on/off switch for the settings screen later.
- Melee: 120 degree arc, 2 metre reach, knockback, 0.6 second cooldown.
- One placeholder zombie (green capsule): walks straight at the player, attacks when close,
  dies. A new one appears 1.5 seconds after a kill.
- The player can die: "YOU DIED" shows and the arena restarts after 3 seconds.
- A small display: health and ammunition, top left.
- 37 new tests (103 in all), covering damage, ammo and reload states, health limits, aim,
  melee, the zombie and death. Checked in a headless browser with a simulated finger on FIRE.

**One thing found while testing:** GUT crashed the whole test run when a test waited on a
signal of a zombie that was freed during the wait. The game itself was fine. The test now
connects to the signal directly.

**Milestone M1 hand-over (Move and fight).** For the owner to try, on the web page or with
the new `.apk`:

1. Run around with the left thumb. Is the speed right? Is the camera too near or too far?
2. A green zombie walks at you. Face it by running towards it, then hold FIRE. Does it die
   in three shots? Does the ammunition count go down, and does it reload at zero?
3. Let the zombie reach you. Health should drop by 10 a second, and at 0 "YOU DIED" shows.
4. Press HIT next to a zombie: it should be pushed back and die on the second hit.
5. Are the buttons the right size and in the right place for your thumbs?

**Could not be checked here:** how the controls feel in the hand, and the real frame rate.

**A question for the review:** on the phone there is no aim stick, so the player aims by
running towards a zombie, and the 30 degree cone is narrow. If shooting feels fiddly, the
cone can be widened, or aim assist can pick the nearest zombie in any direction. Both are
one-number changes.

**Suggested commit message:** `Add combat: health, pistol, aim assist, melee, a zombie, player death and a display`

---

## 11 December 2026: Art direction and camera angle

**What was done:** the owner's reference pictures were turned into `docs/ART_DIRECTION.md`
(decision 27). The follow camera now sits higher and farther with a narrow view angle
(offset (0, 19, 12.5), 32 degrees), which gives the flat, map-like view of the references.

**How to test:** at the M1 review, look at the camera: is this the angle and distance you
want? Both are single numbers.

**Suggested commit message:** `Add the art direction note and set the camera to the reference angle`

---

## 11 December 2026: M1 review, first feedback

**The owner said:** aim at the nearest zombie in any direction, but subtly; and things look
blurred while moving fast, sharp while moving slowly.

**What was done**

- Aim assist now picks the nearest zombie that can be seen, in any direction, within 15
  metres. The body eases round to it (`aim_turn_speed`) and no longer snaps.
- Blur: the likely cause is that the player moved 60 times a second while the phone draws 90
  or 120 pictures a second, and the camera followed the stepped position. Godot's physics
  interpolation is now on, and the camera follows the smoothed position. This is the agent's
  best explanation; it could not be seen here, because there is no phone on this machine.
- 3 new tests (106 in all).

**How to test:** install the new `.apk` or reload the web page. Run fast in a straight line
and look at the capsule and the box edges: are they sharp now? Then hold FIRE with a zombie
behind you: the body should turn round smoothly and the zombie should be hit.

**If the blur is still there:** tell the agent whether it is on the web page, the `.apk` or
both, and whether the whole picture blurs or only the player.

**Suggested commit message:** `Aim at the nearest zombie in any direction, gently; smooth movement between physics steps`

---

## 11 December 2026: The blur, measured

**What the owner's video showed.** The phone draws 90 pictures a second. The recording was
measured frame by frame: the player's place on screen steps "forward, forward, back" every
three pictures. Each single picture is sharp; the back-and-forth is what the eye sees as
blur. The zombies move slowly, so they do not show it.

**Checked against the game.** A probe ran the arena at 90 drawn frames and 60 physics steps
a second and printed the player's screen position:

- without Godot's physics interpolation (the build before `e637751`): +3.5, +3.3, -6.8
  pixels, repeating. This is the pattern in the video.
- with it (the current build): a smooth run of small steps, no back-step.

So the fix of the last entry works, and the video shows the older build. Browsers keep old
copies of the game files.

**What was done:** a build label at the top of the screen (`build 12`, from
`game/scripts/build_info.gd`), so the owner can see which version is running. The agent
raises it with every task. 107 tests.

**How to test:** reload the web page until the top of the screen says `build 12` (close the
tab and open it again if it does not), then run fast. The player should be sharp.

**Also seen in the video:** the owner plays with the phone upright. The game is designed
for landscape, so in upright view the health and ammunition text is very small. Question
for the owner below.

**Suggested commit message:** `Show a build label on screen; record the blur measurement`

---

## 11 December 2026: M0 and M1 reviewed; aim assist made less automatic

**The owner said:** will play in landscape; the blur is gone; shooting zombies behind the
player without turning looks wrong and makes it too easy; start the next milestone.

**Reviews:** M0 (tools ready) and M1 (move and fight) count as passed with this change. The
tasks of groups 0.3, 1.1 and 1.2 that the agent did are ticked. The owner tested in the
browser; the `.apk` has not been reported on, so "runs on the phone as an app" is still
unconfirmed.

**What was done (build 13)**

- Aim assist helps only with zombies inside a 120 degree cone in front. The player has to
  turn roughly towards a zombie by moving; the assist does the rest.
- The body turns first, and the gun fires only when it points within 10 degrees of the
  zombie. Shots no longer leave sideways or backwards.
- Both numbers are exported (`aim_cone_degrees`, `fire_alignment_degrees`).

**How to test:** with a zombie behind you, hold FIRE: nothing should be hit. Run towards it
so it is in front, hold FIRE: the body turns the last part and then shoots.

**Suggested commit message:** `Aim assist: only in front, and the body turns before the gun fires`

---

## 11 December 2026: Group 1.3, the horde (agent tasks), and the M2 hand-over

**What was done (build 14)**

- `HordeManager`: a pool of 60 zombies kept as numbers in arrays, not as nodes. Nothing is
  created or freed while playing.
- Flow field on a 1 metre grid, rebuilt every 0.35 seconds in small slices so it never
  causes a hitch. Zombies walk round the boxes to reach the player.
- Spatial hash with 2 metre cells keeps zombies apart. Each zombie decides its direction
  on every fourth physics step (four think groups); movement runs every step.
- The whole horde is drawn in one batch (one `MultiMesh`).
- The pistol, the melee swing and aim assist work on horde zombies.
- `WaveDirector`: zombies appear at the map edges in waves. Wave 1 has 8, each later wave
  6 more, up to the pool of 60. The day and night loop (group 1.4) will drive this later.
- Debug readout, top right: frames per second, frame time, zombies alive, and a SOAK TEST
  button. Soak test on: 50 zombies are kept alive and the player cannot be hurt.
- 19 new tests (126 in all).

**Measured here, without drawing:** 50 zombies cost 2.0 ms per physics step on this server
(4.9 ms before the flow field's inner loop was rewritten). A cheap phone is several times
slower, so this is not a pass; only the phone test is.

**Milestone M2 hand-over (gate 1).** The plan's check is: 50 zombies hold at least 30
frames per second for five minutes on the test phone.

1. In the browser, for a first look: play a few waves. Do zombies come round the boxes and
   crowd you without standing inside each other?
2. Press SOAK TEST (top right). The count should climb to 50. Run around for a while.
3. The real gate needs the app, not the browser: the browser uses a different renderer and
   is slower. Ask the agent for an `.apk`, switch SOAK TEST on, play five minutes, and
   report the FPS line at the start and at the end, and whether the phone got hot.

**Could not be checked here:** frame rate on a phone, and heat.

**Known limits of the grey-box horde:** the player can walk through zombies (they are not
physics bodies, as the plan chose); zombies at the screen edges look tilted, which is the
camera's perspective, not a fault.

**Suggested commit message:** `Add the horde: pooled zombies, flow field, separation, waves, debug readout and soak test`

---

## 11 December 2026: M2 review: too easy to escape

**The owner's video (soak test, browser, on the phone)** showed two things.

- **Frame rate:** 89 to 91 frames per second with 50 zombies, for the 34 seconds recorded.
  That is three times the gate's 30, in the browser, which is slower than the app. The
  agent counts gate 1 as passed on that evidence. Not done: the full five minutes and a
  heat check. If the owner wants them, an `.apk` run settles it.
- **The problem:** the player (6 m/s) simply outran the zombies (2.6 m/s), and all 50
  followed in one tight pack behind.

**What was done (build 15)**

- Player speed 6 to 5 m/s. Ordinary zombies 2.6 to 3.4 m/s, each up to a quarter faster or
  slower. 15 in 100 are runners at 5.4 m/s, a little faster than the player.
- Zombies now appear in a ring 17 to 26 metres around the player, just out of view, so they
  close in from every side. (The plan said "at the map edges"; an edge is still used when no
  spot in the ring is free.)
- Every number is exported. 2 new tests (128 in all).

**How to test:** switch SOAK TEST on and try to run away. You should be cut off from the
sides and caught by runners unless you fight.

**Suggested commit message:** `Make the horde harder to escape: faster zombies, runners, spawning all around the player`

---

## 11 December 2026: Group 1.4, the core loop (agent tasks), and the M3 hand-over

**What was done (build 16)**

- `GameState` autoload: the run's clock. Day (3:00), dusk (0:20), night (2:00), dawn, then
  the next day. Surviving night three wins; dying loses. It only keeps time and sends signals.
- One balance resource (`game/assets/balance.tres`, numbers in
  `game/scripts/data/balance.gd`): phase lengths, horde size per night (25, 40, 55), loot
  per day, medkit strength, starting ammunition.
- Pickups on the ground, collected by walking over them: ammo boxes (yellow, 12 rounds),
  medkits (red), notes (white). Each day places new ones on free ground: 5, 6, 7 ammo boxes,
  2, 2, 3 medkits and 2, 2, 1 notes.
- The HEAL button uses a medkit (50 health). The player carries at most 5.
- The display shows the clock, health, ammunition, medkits and notes.
- Placeholder day and night lighting: the sun moves, the light turns warm at dusk and dark
  blue at night.
- The horde comes at night and is burned off at dawn. After a win or a loss the arena
  restarts after 5 seconds. The soak test still works and stops the clock.
- 17 new tests (143 in all). Day, dusk and night were looked at in screenshots.

**Milestone M3 hand-over (Core loop).** The plan's check: a three-night run can be won and
lost, and it is fun with grey boxes. "If it is not fun now, art will not fix it."

1. Play whole runs in the browser (about 16 minutes if you survive all three nights).
2. By day: can you find the yellow, red and white boxes? Is 3 minutes too long or too short?
3. At night: is it tense? Too easy, too hard? Can you see the zombies in the dark?
4. Do ammunition and medkits run out at the right rate?
5. Most important: is it fun? What is boring, what is frustrating?

The plan asks for ten full runs by the owner, with the numbers tuned between them. Tell the
agent what felt wrong and it changes the numbers; every one of them is in the balance file.

**Could not be checked here:** whether it is fun. That is the owner's call.

**Suggested commit message:** `Add the core loop: day and night clock, balance resource, pickups, healing, lighting`

---

## 11 December 2026: M3 reviewed; the axe replaces the gun for now (build 17)

**The owner said:** the game should be mostly escaping from the zombies and killing them,
like Days Gone; go on to the asset pipeline, because the feel can only be judged with real
models; do not give the character a gun yet, give him a long lumberjack axe.

**What was done**

- The pistol is switched off (`pistol_enabled` in the balance resource). No ammunition is
  placed, and the ammunition line and the FIRE and LOAD buttons are hidden.
- The axe: 2.4 metre reach, 140 degree arc, one blow kills an ordinary zombie, 0.65 seconds
  between swings, knockback. The big button is now AXE. The player turns towards the nearest
  zombie in front before the swing.
- A grey-box axe is carried over the shoulder and sweeps across the front on every swing.
- Decision 29 records the direction. 2 new tests (145 in all).

**How to test:** reload until the screen says `build 17`. Hold AXE with zombies in front:
each swing should clear the ones in the arc. Is the reach and the pause between swings right?

**Suggested commit message:** `Axe instead of the gun for now; record the escape-and-kill direction`

---

## 11 December 2026: Group 2.1, the asset pipeline (first part), and the first model

**What was done (build 18)**

- `art_src/lib/asset_lib.sculta`: the shared defaults (faceted, origin at the bottom centre)
  and helper macros. `art_src/lib/palette.sculta`: 40 named colours, following
  `docs/ART_DIRECTION.md`. `art_src/ref_palette.sculta` builds the swatch sheet
  (`art_out/ref_palette.png`).
- The validator, `tools/validate_asset.sh`. It checks names, closed shapes, loose pieces,
  triangle budget, size, origin, and that every face has a palette colour. The checks run
  inside Godot (`tools/validate_asset.gd`), because Godot can read the model file as well as
  Sculta's report; decision 21 called it a plain shell script. `tools/build_assets.sh` runs
  it on every build and fails if a model fails.
- Preview pictures now leave out the collision part.
- The Godot import script (`game/scripts/import/model_import.gd`), set as the default for
  every model: one palette material, a box collision shape where a box fits, and the colour
  correction. Measured on the Compatibility renderer: the crate's lid shows (0.66, 0.54,
  0.38), exactly the palette value; before the correction it showed (0.39, 0.25, 0.11).
- The asset catalogue page (`art_out/index.html`, published at `/assets/` on the web page):
  every model with its four-view picture, a viewer to turn it (`<model-viewer>` 4.4.0), its
  triangles, size and revisions from Git.
- The first model, `prop_crate_a`, through the model steps: spec, generator, colours,
  collision part, validator, previews, export into the game. 156 triangles.
- 6 new tests (151 in all).

**How to test:** open `https://chaoticemperor.github.io/supreme-carnival/assets/`. You
should see the crate and the palette sheet, and be able to turn the crate with a finger.

**For the owner to decide (plan steps marked for the owner):** the palette, and the crate.
Say "fine" or what to change; three rounds at most per model.

**Still open in group 2.1:** the scale figure in the pictures and the animation contact
sheets (they come with the zombie). **Could not be checked here:** the colours on the Mobile
(Vulkan) renderer, which only the `.apk` uses. The material is set so that both renderers
should agree, but only a phone can show it.

**Suggested commit message:** `Asset pipeline: shared library, palette, validator, import script, catalogue, and the first crate`

---

## 11 December 2026: Group 2.2, wall kit and the first house (build 19)

**What was done**

- The building kit, `art_src/lib/kit.sculta`: wall shapes on the 1 metre grid, and four kit
  pieces built from it: `kit_wall_2m_a`, `kit_wall_4m_a`, `kit_wall_door_a`,
  `kit_wall_window_a`. Each has a spec and passes the validator.
- `bld_house_small_a`: a red house, 6 by 4 metres, put together from the same kit shapes by
  its script, with a dark overhanging gable roof, a chimney and a stone slab. 596 triangles
  were allowed 900. It passed the validator on the second build (the first spec forgot the
  chimney's height).
- The import script now joins all visible parts of a model into one mesh, so a house costs
  one draw call instead of twelve.
- Two houses and six crates stand in the test arena. Grey boxes give way to them, they block
  the player, and the horde walks round them. 2 new tests (153 in all).

**How to test:** reload until the screen says `build 19`. Walk left and up from the start:
a red house and three crates are there. The catalogue page shows all seven models.

**For the owner:** are the kit pieces and the house the look you want (three rounds at most
per model)? The red is strong on purpose (one strong hue per kind of thing); the lighting is
still the placeholder, so colours in the game are brighter than on the catalogue page.

**Suggested commit message:** `Add the wall kit, the first house, and real models in the arena`

---

## 11 December 2026: Group 2.2, the zombie and its animations (build 20), and the M4 hand-over

**What was done**

- `chr_zombie_base`: the zombie as eleven rigid parts, one per bone, each with its origin at
  its joint (236 triangles). Spec, generator, validator and previews as for every model.
- Pose tables for two clips in `art_src/anim/`: `zombie_shamble_loop` (1.2 seconds, loops)
  and `zombie_attack` (0.7 seconds, plays once). The format is explained in
  `art_src/anim/README.md`.
- In the game: `PoseClip` reads a pose table and eases between its key poses; `PartRig`
  works out where every part is for a pose. The horde's view draws all zombies with the
  model, in eleven batches. A zombie plays the attack while it strikes and the shamble
  otherwise, faster if it is a fast zombie. No skeleton node is used (decision 30).
- Contact sheets: `tools/build_assets.sh` draws every clip as a strip of eight moments, side
  and front, each beside a grey block 1.8 metres tall. They are on the catalogue page.
- 8 new tests (161 in all). Looked at in the game window and in a headless browser with the
  soak test on: 50 animated zombies, two houses, six crates, no errors.

**Milestone M4 hand-over (Asset pipeline).** Open
`https://chaoticemperor.github.io/supreme-carnival/assets/` and the game (`build 20`).

1. The palette sheet: are these the colours you want? Anything too dull, too bright, missing?
2. The crate, the four wall pieces and the house: is this the look? (Three rounds at most
   per model.)
3. The zombie: its shape, and the two animation strips. Does the shamble read as a zombie
   or as a robot? The plan's own question at this point is whether to switch to a
   "toy-figure" style if it reads as robotic.
4. In the game: wait for night, or press SOAK TEST. Do the zombies look right from the
   game's camera? Does the axe feel right against them?

**Not done yet in this milestone's groups:** nothing; the player character is group 3.1.

**Could not be checked here:** the frame rate with the model zombies on your phone (this is
gate 2, milestone M5), and the colours on the Mobile renderer of the `.apk`. In the game the
colours are brighter than on the catalogue page, because the lighting is still the
placeholder.

**Suggested commit message:** `Add the zombie model, pose-table animation, the model horde and contact sheets`

---

## 11 December 2026: M4 reviewed; research; M5 hand-over (gate 2, build 21)

**The owner said:** proceed with the next milestone; first read the Unreal Engine 5.9
documentation and the YouTube channel Coding Quests for anything useful.

**Research:** `docs/RESEARCH_NOTES.md`. Seven Unreal pages were read for ideas that do not
depend on the engine; most confirm what the project already does (the horde as plain data,
one material, few draw calls). Of the YouTube channel only the video titles could be read.

**What was done for M5**

- Zombies out of view (more than 24 metres from the player) are redrawn only on every fourth
  physics step. This is the "animation budget" idea.
- The debug readout shows draw calls (`DRAWS`), so the number can be read on the phone.
- Measured here without drawing: 50 model zombies cost 2.9 ms per physics step, of which
  the eleven-part drawing is about 0.5 ms. 1 new test (162 in all).

**Milestone M5 hand-over (gate 2).** The plan's check: 50 animated zombie models hold at
least 30 frames per second on the test phone, and the shamble does not read as robotic.

1. Reload until the screen says `build 21`. Press SOAK TEST and wait for `ZOMBIES 50`.
2. Run around for a few minutes. Report the FPS line and the DRAWS number, at the start and
   at the end.
3. Look at the zombies walking and striking. Zombie or robot?

The browser is slower than the app, so 30 or more in the browser is a pass. If it is below
30 there, ask for an `.apk` before deciding anything.

**Suggested commit message:** `Research notes; redraw far zombies less often; show draw calls`

---

## 11 December 2026: Gate 2 passed in the browser; ideas from seven videos applied (build 22)

**Gate 2.** The owner ran the soak test of build 21 in the phone's browser and reported
90 frames per second with 50 animated zombies. The screenshot sent with it shows 63 at one
moment, with all 50 zombies bunched on the player, 122 draw calls, phone held upright. Both
are far above the 30 the gate asks for, so the frame-rate part of gate 2 counts as passed.
Not reported: how long the test ran, heat, and whether the shamble reads as a zombie or a
robot. Not tested: the installed app.

**Videos.** The owner allowed reading video subtitles. Seven were read in full; YouTube
refused the rest. `docs/RESEARCH_NOTES.md` now says what each one says and what we do with it.

**Changed in the game:**

- Zombie attack (`horde_steering.gd`, `horde_manager.gd`): the zombie stops and raises its
  arms for `attack_windup` (0.4 s), then the blow lands, and only if the player is still within
  `attack_hit_range` (1.7 m). Before, the damage came the instant a zombie was in range.
- Camera (`follow_camera.gd`): the view leads `look_ahead` (1.8 m) towards where the player
  faces, with its own slow smoothing. 0 switches it off.
- Axe (`player_combat.gd`): a press made while the last swing recovers is remembered for
  `swing_buffer` (0.25 s).

**Checked:** `tools/run_tests.sh` passes, 166 tests (4 new), launch OK. Not looked at on a
screen by the agent; the feel is the owner's to judge.

**Owner's test steps:**

1. Reload until the screen says `build 22`.
2. Let one zombie reach you and watch it: it should stop, raise its arms, then strike. Step
   away while the arms are up; the blow should miss.
3. Run in a circle: the view should sit a little ahead of the player. Say if it feels
   seasick or lazy.
4. Tap AXE quickly several times: no tap should feel swallowed.

**Suggested commit message:** `Zombie wind-up, camera look-ahead, axe press buffer; video notes; gate 2 result`

---

## 11 December 2026: Group 3.1, the player's model and first animations (build 23)

M6 has begun (gate 2 passed, see the entry above).

- **Shared body.** `art_src/lib/character.sculta` now holds the eleven body parts as macros
  that take colours. `chr_zombie_base` uses them; its model file came out byte for byte the
  same as before.
- **`chr_player_base`.** A woodcutter: rust-red jacket, yellow cap, blue trousers, dark boots,
  green pack. Twelve parts; the pack is its own part hanging from the chest (`PartRig` learnt
  the bone `backpack`). Validator: valid, first round.
- **Animations** (`art_src/anim/player_*.json`): idle, run, axe, hit, death. Judged from the
  contact sheets; the death was corrected once (the feet sank into the ground).
- **In the game.** `player_view.gd` draws the model in place of the grey capsule, picks idle
  or run from the speed, plays axe, hit and death once, and eases every change of clip over
  0.1 s. The axe itself is still the grey one from before and is not yet in the hand.

**Checked:** asset build passes (9 models valid, 7 contact sheets). `tools/run_tests.sh`
passes, 170 tests (4 new). Screenshots of the web build in a headless browser: the player is
shown standing, running and swinging, no page errors. Feet sliding was not measured.

**Owner's test steps:** reload until `build 23`. Stand, run, swing the axe, get hit, die.
Say whether the player is easy to find among zombies, and whether the run looks right.

**Suggested commit message:** `Player model on a shared body, with idle, run, axe, hit and death animations`

---

## 11 December 2026: Characters rebuilt to the owner's new standard (build 24)

The owner sent two reference pictures and asked: "Can we design our character to this
standards". Yes; `docs/ART_DIRECTION.md` has a new section saying what was taken from them.

- `art_src/lib/character.sculta` rewritten: every body part is now a loft through
  eight-cornered rings (tapered, cut corners, flat shading), with chunkier proportions. The
  joints moved (hips 0.80 m, neck 1.36 m), so the body is the same 1.8 m tall with a bigger head.
- The player gained a cap, a belt with a pouch, and a bedroll on the pack (14 parts).
- The zombie uses the same new body, in its old colours, with no extras yet.
- Zombie steering: a zombie winding up no longer freezes; it stops approaching but still
  makes room for others (a crowd test failed once with the freeze).
- Specs: zombie 0.92 x 0.45 x 1.80 m, up to 2,000 triangles; player 0.92 x 0.72 x 1.84 m, up
  to 2,500.

**Checked:** asset build passes (9 models valid). `tools/run_tests.sh` passes twice, 170
tests. Looked at the previews and the contact sheets; two rounds on the player (the first
had a bald head with a yellow disc).

**Not checked, and it matters:** a zombie now has about 1,700 triangles where it had under
200. Fifty of them are about 87,000 triangles, drawn twice with shadows. Gate 2 was passed
with the old model, so **the soak test has to be repeated on the phone with build 24**. If
it drops, the zombies can use six-cornered rings.

**Owner's test steps:** reload until `build 24`. Look at the player and the zombies. Open
the asset catalogue (`/assets/` on the web page) to turn the models round. Press SOAK TEST
and report FPS.

**Suggested commit message:** `Characters rebuilt as faceted, chunky figures with layered pieces`

---

## 11 December 2026: Folded-paper look, first pine and rock, warm low sun (build 25)

The owner's second request of the day on the look (`docs/ART_DIRECTION.md`, last section).

- **Characters:** rings now have six corners with a crease front and back (also about a
  quarter fewer triangles than build 24). The player wears a flared coat with a pale hem, a
  short cape with a pale edge, and a pointed cap: 18 parts, 2.02 m to the cap's tip.
- **New models:** `env_tree_pine_a` (6.4 m, only the trunk blocks) and `env_rock_a`. Both
  valid. Nine pines and four rocks stand in the test arena.
- **Light:** the sun is lower and warmer, the ambient cooler, the ground pale and warm.

**Checked:** asset build passes (11 models valid). `tools/run_tests.sh` passes, 170 tests.
One screenshot of the web build in a headless browser: pale ground, long violet shadows,
rust pines, the player in coat and cap; no page errors.

**Not checked:** frame rate on the phone (the soak test is still owed since build 24);
night, dusk and dawn with the new light; white HUD text on the pale ground was not judged
on a phone. The zombies have the creased body but no paper clothes yet. The houses, crates
and grey boxes are still in the old look.

**Owner's test steps:** reload until `build 25`. Walk among the pines. Say what is closest
to what you want and what is furthest. Press SOAK TEST and report the FPS.

**Suggested commit message:** `Folded-paper characters, a pine and a rock, warm low sun`

---

## 11 December 2026: Characters back to the box figures (build 26)

The owner compared the looks and chose the first box character over the faceted (build 24)
and folded-paper (build 25) ones. Restored from build 23: `art_src/lib/character.sculta`,
the player generator, both character specs and the two tests. The player and zombie model
files are byte for byte those of build 23, so the zombie is again the model gate 2 was passed
with, and the soak test does not need repeating for it.

Kept from builds 24 and 25: the pine, the rock, the warm low sun and pale ground, and the
steering fix (a zombie winding up still makes room). `docs/ART_DIRECTION.md` records the
decision.

**Checked:** asset build passes (11 models valid); `tools/run_tests.sh` passes, 170 tests.

**Owner's test steps:** reload until `build 26`; the player and zombies are the box figures
again, among the pines in the new light.

**Suggested commit message:** `Characters back to the box figures, on the owner's choice`

---

## 11 December 2026: The catalogue's four views are drawn by the game engine (build 27)

The owner asked why the four small views and the turnable 3D view of a model look different.
They came from two different programs (Sculta's preview and Google's model viewer), neither
of them the game. On the owner's "Yes, do that":

- `tools/render_views.gd` (new) draws front, right side, top and three-quarter views of a
  model with Godot, through the game's own import and colours.
- `tools/build_assets.sh` runs it for every game model and writes `art_out/<name>_views.png`.
- The catalogue shows that picture and says so. `ref_palette` is not a game model and keeps
  Sculta's preview. Sculta's preview is still made for every model (rule 17).

The turnable 3D view is unchanged and still has the browser viewer's own light and colours.

**Checked:** asset build passes (11 models valid, 10 view pictures); looked at the player's
and the house's pictures (the first round's three-quarter view leaned over; fixed).
`tools/run_tests.sh` passes, 170 tests. The game itself did not change.

**Owner's test steps:** open the asset catalogue (`/assets/` on the web page) once the page
has rebuilt; the left picture of each model now matches the animation strips below it.

**Suggested commit message:** `Catalogue: four views drawn by the game engine`

---

## 11 December 2026: Modular character system on a skeleton (build 28)

The owner's decision 31. Everything is described in `docs/CHARACTERS.md`.

- **Part kit** `chr_kit_base` (Sculta): 15 body parts and 14 pieces (brow, beard, two
  hairs, straw hat, police cap, soft cap, open jacket, tie, badge, apron bib and skirt,
  backpack, belt). Valid.
- **In Godot** (`game/scripts/characters/`): `CharacterKit`, `CharacterGenerator` with
  `assets/characters/archetypes.json` (farmer, policeman, shopkeeper, office worker,
  resident), `PoseAnimations` (the existing pose tables as one shared animation library),
  `ModularCharacter` (own `Skeleton3D`, `BoneAttachment3D` per bone, `AnimationPlayer`).
- **In the game:** `ModularHordeView` and a debug button `ZOMBIES: BOX / MODULAR` under the
  soak-test button. The default is still the box horde. The player is unchanged.
- **Catalogue:** a line-up picture under `chr_kit_base` (box zombie beside the five
  archetypes, as villagers and as walking zombies), drawn by `tools/render_lineup.gd`.

**Checked:** asset build passes (12 models valid). `tools/run_tests.sh` passes, 178 tests
(8 new: the kit, roles, archetypes, seeds, the skeleton, animation, the horde view). Looked
at the line-up. One web-build screenshot in a headless browser with the soak test and
`ZOMBIES: MODULAR`: 50 different zombies drawn, no page errors, **2,252 draw calls** where
the box horde makes about 120 to 190.

**Found on the way:** a pose set before a character's first frame does not reach the parts
hanging from the bones; the line-up tool poses the characters on the second frame.

**Not checked:** the frame rate on the phone, which is the point of the button. Also not
done: modular player, death and hit animations for modular zombies, level of detail.
`test_arena.gd` has grown to 173 lines, over the 150 the rules ask for.

**Owner's test steps:**

1. Open the asset catalogue (`/assets/`), find `chr_kit_base`, and look at the line-up.
2. In the game (reload until `build 28`): press SOAK TEST, wait for `ZOMBIES 50`, note FPS
   and DRAWS. Press `ZOMBIES: BOX` so it reads `ZOMBIES: MODULAR`, note FPS and DRAWS again.
3. Say which look you want, and send both pairs of numbers.

**Suggested commit message:** `Modular character system: part kit, skeleton, archetypes, seeded generator, horde comparison`

---

## 12 December 2026: Modular zombies drawn in batches (build 29)

The owner measured build 28 on the phone: box zombies 60 frames per second, modular zombies
on skeletons 36 to 45 (2,006 draw calls on the screenshot), and asked whether it can be
optimised.

- `ModularHordeView` is now a batched view (it extends `HordeView`): one `MultiMesh` per kind
  of part in the kit, every copy in its own colour, pieces a zombie does not wear left
  hidden, kinds nobody wears not drawn at all.
- The skeleton version is kept as `SkeletonHordeView` for comparison.
- `HordeViews` holds the three and the debug button now steps BOX, MODULAR, SKELETONS.
  `test_arena.gd` is back to 164 lines.
- `CharacterKit` gained `pose()` and `plain_mesh()` (a colourless copy for batches).

**Checked:** `tools/run_tests.sh` passes, 180 tests (2 new). Web build in a headless
browser with the soak test and `ZOMBIES: MODULAR`: 50 different zombies, **281 draw calls**
(2,252 with skeletons), no page errors.

**Not checked:** the frame rate on the phone. Also open: the box horde gave 90 before build
25 and 60 now; the pines, the rocks and the long shadows of the low sun came in between, or
the browser is capping at 60. Not investigated yet.

**Owner's test steps:** reload until `build 29`. SOAK TEST, wait for `ZOMBIES 50`. Press the
second button to step through BOX, MODULAR and SKELETONS, and note FPS and DRAWS for each.

**Suggested commit message:** `Modular zombies drawn in batches; three-way horde view switch`

---

## 12 December 2026: Modular zombies are the default; the player comes from the kit (build 30)

The owner measured build 29 on the phone: modular zombies in batches 60 frames per second,
the same as the box horde (skeletons: 36 to 45). So, as announced:

- The horde is drawn as modular zombies by default. The debug button still steps to BOX and
  SKELETONS.
- The player is the new archetype `woodcutter` (yellow cap, rust shirt with short sleeves,
  blue trousers, pack, belt), built by `PlayerView` as a `ModularCharacter` on a real
  skeleton, with the five player animations from the shared library. The old model
  `chr_player_base` is no longer used by the game; it stays in the catalogue for now.
- An archetype marked `"player": true` is never given to a zombie.

**Checked:** `tools/run_tests.sh` passes, 180 tests. Web build in a headless browser: the
woodcutter stands, runs and swings; no page errors.

**Not checked:** box and modular both read exactly 60 on the phone, where the box horde
read 90 before build 25. Either the browser is capping at 60 or the new pines and long
shadows cost the same in both. Not investigated. The axe is still the grey one and is not
in the hand. Modular zombies have no hit or death animation yet.

**Owner's test steps:** reload until `build 30`. The player is the woodcutter; the zombies
are villagers. Run, swing, get hit, die. Then SOAK TEST and report FPS.

**Suggested commit message:** `Modular zombies by default; the player is a woodcutter from the kit`

---

## 12 December 2026: Group 3.2, the village map, first version (build 31)

The owner sent an island picture as inspiration for the environment and said to proceed
with the milestone (M6). `docs/ART_DIRECTION.md` has a new section on what was taken.

- **Eight new models,** all valid: `env_tree_pine_b` (green, 5.6 m), `env_tree_pine_c`
  (young, 3.4 m), `env_rock_b`, `prop_fence_a`, `prop_woodpile_a`, `prop_campfire_a`,
  `env_grass_tuft_a`; `env_tree_pine_a` rebuilt from cones (144 triangles, was 576).
  Shared tree shapes are in `art_src/lib/env.sculta`.
- **The map** (`village.tscn`, was `test_arena.tscn`): `VillageWorld` builds sand, a grass
  clearing, a road with a lane across it, ten houses, fences in front of five, woodpiles
  beside five, two campfires, a forest edge of 230 pines with 160 more beyond it for the
  eye, 26 pines and 12 big rocks in the village, 45 small rocks, 14 crates, 380 grass tufts.
  `VillageLayout` places them (houses by hand, the rest from a seed). The grey boxes, the
  grey walls and `arena_props.gd` are gone.
- **Batches:** `PropBatch` draws every copy of a model in one call and gives each a
  collision box. The whole world is 19 nodes.
- The sun is a little higher (22 to 44 degrees).

**Checked:** asset build passes (19 models valid). `tools/run_tests.sh` passes, 181 tests
(8 for the village replace 7 for the arena). Two screenshots of the web build in a headless
browser, at the crossroads and in the forest edge: 283 to 292 draw calls with no zombies, no
page errors.

**Not checked:** frame rate on the phone with the village and a horde; night in the
village; whether zombies get stuck (the plan asks for 20 runs). Known gaps: all ten houses
are the same model; the building kit is not complete; no visibility ranges; loot was not
looked at in the new map. Found on the way: Sculta's `loft` turns four corners into twelve
sides, so the character kit has more triangles than it needs; cones do not.

**Owner's test steps:** reload until `build 31`. Walk the road and the lane, go round a
house, through a fenced yard, into the forest edge. Say what looks right and what looks
wrong. Then SOAK TEST and report FPS.

**Suggested commit message:** `Village map: ground, road, ten houses, yards, forest edge, in batches; eight environment models`

---

## 12 December 2026: The axe in the hand, zombies flinch and fall, three kinds of house (build 32)

The owner: "Proceed with the axe, zombie animations and house variants".

- **Axe.** New model `wpn_axe_a` (handle and steel head, 1.25 m). `PlayerView` puts it on
  the `right_hand` bone (`ModularCharacter.carry`); the swing clip now also turns the hand,
  so the axe tips forward as it sweeps. The grey box axe (`axe_visual.gd`) is deleted. The
  validator learnt `origin: grip` for carried things.
- **Zombies.** Two new clips, `zombie_hit` (0.3 s flinch) and `zombie_death` (0.8 s fall
  backwards). `HordeManager` records when each zombie was last hurt and when it was killed;
  `HordeView` (so both the box and the modular horde) plays the flinch, and keeps showing a
  killed zombie while it falls. A fallen zombie's place in the pool is not given away for
  1.2 s if another is free. Sunrise still removes zombies at once.
- **Houses.** `bld_house_small_b` (cream, low rust roof, blue door) and `bld_house_long_a`
  (blue-grey, 8 m, three front windows), both from the kit and valid. The street is four
  red, three cream and three long houses.

**Checked:** asset build passes (22 models valid). `tools/run_tests.sh` passes, 183 tests
(2 new). A picture of the woodcutter with the axe standing, running and swinging, drawn by
Godot. One web-build screenshot at the crossroads: three kinds of house, the axe carried, no
page errors.

**Not checked:** the flinch and the fall were not seen on a screen by the agent, only
tested. From the game camera the axe head is seen edge-on and is thin. The frame rate on the
phone. `horde_manager.gd` (190 lines) and `horde_view.gd` (168) are over the 150 the rules
ask for and want splitting.

**Owner's test steps:** reload until `build 32`.

1. Look at the street: red, cream and long blue houses.
2. Swing the axe; it should be in the woodcutter's right hand and sweep with the swing.
3. Hit a zombie once: it should flinch. Kill one: it should fall backwards and lie a moment.
4. SOAK TEST, and report FPS.

**Suggested commit message:** `Axe in the hand, zombie hit and death, two more houses`

---

## 12 December 2026: Trial of the look, and the silhouette check (build 33)

The owner's answers to the report's questions are decisions 32 and 33. This entry is the
trial; nothing in the game changed.

- **Shared macros** (`art_src/lib/asset_lib.sculta`): `shade` (a colour that darkens
  towards the part's base and underside), `ground_fade` (a fade towards the ground's shade
  at the foot), `soft_edges` (a narrow bevel with weighted normals).
- **Three trial models,** names ending in `_x`, valid, not used in the game:
  `prop_crate_x` (380 triangles; the crate has 156), `bld_house_small_x` (604; 492),
  `env_tree_pine_x` (144; 144).
- **Validator:** a spec may say `colours: shaded`; then darkened palette colours are
  allowed and only missing or plain white colours are faults.
- **Catalogue:** a section at the top shows current models above and trials below, from the
  game camera's angle, on grass, in the game's daylight (`tools/render_compare.gd`). Every
  model has a black silhouette, enlarged and at game size (`tools/render_views.gd`).

**What the pictures show (the agent's reading; the owner decides):**

- Shading and the ground fade are visible from the game camera and cost no triangles: the
  house's walls and the crate's sides darken towards the ground, the pine's skirts read as
  layers. First round was too dark at the foot; softened once.
- The softened edges cannot be seen from the game camera. They are where all the extra
  triangles go (224 on the crate, 112 on the house).
- Silhouettes at game size: characters, houses, pines read. The axe, the fence and the
  grass tuft nearly vanish; for the axe that matters.

**Checked:** asset build passes (25 models valid, 24 silhouettes, two comparisons).
`tools/run_tests.sh` passes, 183 tests.

**Owner's test steps:** open the asset catalogue (`/assets/`) once the page has rebuilt.
The comparison is at the top; each model's silhouette is in its card. Say which of the three
changes to roll out to all models.

**Suggested commit message:** `Trial of the look: baked shading, ground fade, softened edges; silhouette check; platform decisions`

---

## 12 December 2026: Soft shadows (build 34)

The owner asked why the shadows are not soft. Two causes, both Godot defaults: on phones
the shadow filter is "hard" (no smoothing), and one shadow map was stretched over 100 metres
in several splits, so each step of its grid showed as a stair.

- `project.godot`: the directional shadow filter is "soft low" (phones: "soft very low");
  the shadow map is 4096 (phones: 2048).
- `day_night_light.gd`: one shadow map over `shadow_distance` (48 m, a little more than the
  view shows) instead of splits over 100 m, and `shadow_softness` (1.6) for the edge.

**Checked:** `tools/run_tests.sh` passes, 183 tests. One web-build screenshot in a headless
browser: the player's and the houses' shadows have smooth edges; draw calls with no zombies
fell from about 290 to 158, because the scene is drawn into one shadow map, not several.

**Not checked:** the phone. The softer filter costs a little per pixel; the single shadow
map saves draw calls. Which wins there is for the soak test to say.

**Owner's test steps:** reload until `build 34`; look at shadow edges; SOAK TEST; report FPS.

**Suggested commit message:** `Soft shadows: one shadow map over the visible distance, soft filter`

---

## 12 December 2026: Review pass 1: art macros, geometry fixes, shading rolled out; zip export (build 35)

The owner had the catalogue reviewed from outside and asked for "Pass 1" of the findings.

**Macros first, so each fix is made once.**

- Houses: `art_src/lib/kit.sculta` gained "A whole house from the kit". A house is now its
  length in 2 metre bays, depth, door bay, number of back windows, roof rise, chimney place
  and colours; the three house scripts are 20 lines each. (One macro cannot return a whole
  house, because a Sculta macro returns one shape and each colour needs its own part.)
- Pines: `env_pine_skirt` works out every skirt from height, trunk height, base radius and
  number of skirts. Rocks: `env_rock(w, d, h, seed)`.
- `asset_lib.sculta`: `least`, `most` and `jitter` (Sculta has no "if" and no random).

**Fixes.**

- Houses: no sky between the gable walls and the roof (the attic now reaches into the
  roof's thickness); the chimney stands near the ridge and clear of it.
- Grass: the blades no longer dip below the ground.
- Rocks: `env_rock_b` is an uneven rock like `env_rock_a`; two new ones from other seeds,
  `env_rock_c` and `env_rock_d` (not yet placed in the village: that is pass 2).
- Campfire: seven uneven stones; two logs lie across the ring and stick out of it.
- Woodpile: taller end posts, longer base rail. Axe: head 0.08 m thick, wider blade.

**Shading** rolled out as `docs/ART_DIRECTION.md` now says ("Baked shading"). The three
`_x` trial models and `soft_edges` are gone. The crate got shading too (the review's list
left it out; the trial showed it helps and costs nothing).

**Validator:** a spec may list `loose_parts` (all of a house's panes are one part in
several pieces). **Catalogue:** a button "Export everything as a zip"
(`tools/build_review_zip.sh`; the zip is made when the web page is built and holds the
page, pictures, models, scripts, specs and the validator).

| Model | Triangles before | now |
| --- | --- | --- |
| bld_house_small_a | 492 | 468 |
| bld_house_small_b | 492 | 468 |
| bld_house_long_a | 676 | 652 |
| env_tree_pine_a, _b / _c | 144 / 112 | 144 / 112 |
| env_rock_a / _b | 188 / 48 | 188 / 188 |
| env_rock_c, env_rock_d (new) | | 188 each |
| prop_campfire_a | 254 | 470 |
| prop_woodpile_a | 382 | 418 |
| prop_crate_a, prop_fence_a, wpn_axe_a | 156, 64, 24 | the same |
| env_grass_tuft_a | 84 | 76 |

**Checked:** asset build passes (24 models valid). Looked at the four views of twelve models
and six silhouettes. `tools/run_tests.sh` passes, 183 tests. One web-build screenshot: the
village with the new models, no page errors. The zip was built here (192 files, 1.6 MB).

**Not checked:** the zip link on the live page (it exists only after the page rebuilds).
The small rock went from 48 to 188 triangles and there are 45 of them. The campfire and the
axe still nearly vanish at game size in their silhouettes; the axe is thicker but small.

**Suggested commit message:** `Review pass 1: house, pine and rock macros; gable and grass fixes; shading rolled out; zip export`

---

## 12 December 2026: Stylized trial: a house and a pine (build 36)

The owner: the assets look better "but it would be better if it is stylized", with a
request to look at ArtStation, Pinterest or Google Images. What was looked at and taken from
it is in `docs/RESEARCH_NOTES.md`. As decision 33 asks, the result is a trial beside the
current models; nothing in the game changed.

- `bld_house_small_s` (798 triangles; the cream cottage has 468): a steep, thick roof that
  is far too big and kicks out at the eaves, bright rust over cream walls; a stone base;
  heavy dark timbers on the corners and under the eaves; glowing windows in chunky frames
  with sills; a step and an awning at the door; a fat leaning chimney. New macros under
  "Stylized pieces" in `art_src/lib/kit.sculta`.
- `env_tree_pine_s` (144 triangles, as the green pine): four fat skirts with deep lips, each
  tipped its own way, dark below and light on top, a thick tapering trunk, a leaning tip.
  Two rounds: the first was so fat it read as a bush from above.
- The comparison picture is at the top of the catalogue.

**The agent's reading:** in the four views the house has far more character. From the game
camera most of that is hidden under the big roof: what is seen is the roof's size, colour
and kick, the chimney, the step and a strip of timber and glowing window. The roof is very
bright in the game's daylight. The pine's lean and light tip read well from above.

**Checked:** asset build passes (26 models valid); `tools/run_tests.sh` passes, 183 tests.

**Owner's test steps:** open the asset catalogue (`/assets/`): the comparison is at the top;
`bld_house_small_s` and `env_tree_pine_s` have their own cards with four views.

**Suggested commit message:** `Stylized trial: a house and a pine, with research notes`

---

## 12 December 2026: Style bible and the style target scene (build 37)

The owner supplied two reference pictures and asked for a style contract and a small
standalone scene that shows it, to be approved before anything is rolled out.

- **`docs/STYLE_BIBLE.md`**: proportions, palette, light, water and air as rules with the
  macro or value that carries each, and a section on what the references have that this
  pipeline cannot give.
- **Palette:** 21 colours added under "Coast style". `tools/build_palette.sh` (run by the
  asset build) now writes `game/scripts/data/palette.gd` and the reference sheet from the
  palette; a test fails if a script's colour differs from the model's.
- **Six new models,** all valid: `bld_cottage_a` (840 triangles), `env_cliff_a` (282),
  `env_bush_a` (64), `prop_dock_a` (392), `env_tree_pine_d` (144), `env_tree_pine_e` (112).
  New macros: "Coast cottage" in `kit.sculta`; `env_cliff`, `env_blob` in `env.sculta`.
- **Water:** `assets/shaders/water.gdshader` and `water_plane.gd`. The sheet's corners carry
  their distance from the shore, so the shader needs no depth or screen texture.
- **The scene:** `game/scenes/style_target.tscn` (`style_target.gd`), reachable in the game
  through a new debug button STYLE TARGET, with its own FPS and draw-call readout and a
  button back. `tools/render_scene.gd` draws any scene and prints its cost.
- The reference pictures are in `docs/style_refs/` on this machine but kept out of Git
  (public repository, not our pictures).

**Measured** (Compatibility renderer, as the browser uses; the Mobile renderer could not
be run here): 18 draw calls and 14,192 triangles for the whole scene, of which the water
sheet is 7,200. In the web build with its readout on screen: 24 draw calls.

**Checked:** asset build passes (32 models valid). `tools/run_tests.sh` passes, 186 tests
(3 new). The scene was drawn from the game camera and from 1.7 times further back, three
rounds (the first was washed out: sun and sky light together were far above 1; the second
had sun glints in rows). One web-build screenshot through the new button, no page errors.

**Not checked:** frame rate on the phone; the Mobile renderer; night. Not done on purpose:
rolling the style out to the village, moving `VillageWorld` and `archetypes.json` to
`Palette` (both wait for the owner's approval).

**Owner's test steps:** reload until `build 37`, press STYLE TARGET (third debug button),
read FPS and DRAWS, press BACK TO GAME. The same two pictures are at the top of the asset
catalogue.

**Suggested commit message:** `Style bible, coast palette, style target scene with stylized water`

---

## 12 December 2026: the island study (build 38)

The owner sent the island reference again and asked: "Recreate this piece by piece model by
model in this style".

- **Nineteen new models**, all from parameter scripts and the new shared file
  `art_src/lib/island.sculta`: `bld_stilt_house_a`, `bld_stilt_hut_a`, `bld_hut_flat_a`,
  `prop_water_tower_a`, `env_palm_a`, `env_palm_b`, `env_crag_a`, `env_shore_a`,
  `env_shore_b`, `prop_deck_a`, `prop_steps_a`, `prop_awning_a`, `prop_umbrella_a`,
  `prop_pergola_a`, `prop_buoy_a`, `prop_barrel_a`, `prop_pot_a`, `env_fern_a`,
  `prop_ladder_a`. All pass the validator.
- **Twelve palette colours** under "Island study". `asset_lib.sculta` gained `sind`, `cosd`
  and `atan2d`, because Sculta's own work in radians while `rot()` takes degrees.
- **Scene** `game/scenes/island_study.tscn` (`island_study.gd`), seen from a corner with a
  camera without perspective, as the picture is. Opened with the new ISLAND STUDY debug
  button. The parts it shares with the style target moved to `style_stage.gd`.
- **Measured against the reference** (laid over it at 600 x 600): average difference 22
  percent per colour channel; 34 percent of pixels differ strongly. Cost: 48 draw calls,
  about 25,600 triangles.
- **What agrees:** the layout, every kind of object, the terracotta, grey, brown, turquoise
  and palm-green families, warm light from the right.
- **What does not:** our shadows are harder and darker; walls, decks and rocks have no
  plank or stone detail; the rocks are slabs, not many small stones; the palms' fronds are
  straight blades; the sea has no reflection or gradient; the reference has roughly three
  times as many small objects; the reference's camera looks less steeply.
- Stopped after three rounds of revision, as the asset rule says.
- Not done: no phone test; the Mobile renderer was not run.

## 12 December 2026: the island study, second pass (build 39)

The owner asked for another round on the island and for the reference's quality.

- **Camera** now looks down at 45 degrees, not 52, which is what the reference does.
- **Walls** of the three buildings got plank courses: a dark core with one board per course.
- **Rock:** the rim and the crag are now built from stones of about a metre in two tones
  with lighter tops (`isl_stone`, `isl_stones`); the crag has bushes on its ledges.
- **Palms:** four-part bent trunks, nuts, and fronds of three blades that hang. The
  validator learned `origin: foot` for leaning things whose origin is where they stand.
- **Light:** paler, softer shadows (`shadow_strength`, `shadow_softness` in `style_stage.gd`).
- **Sea:** a fan that is pale behind the island and dark at the picture's edge; the lagoon has three tones.
- **Six more models** (`prop_boat_a`, `prop_lifebuoy_a`, `prop_bench_a`, `prop_rail_a`,
  `env_bush_b`, `env_stone_a`) and about twice as many small things placed.
- **Measured:** average difference 18.6 percent per channel (was 22); strongly different
  pixels 24 percent (was 34). Cost rose to 63 draw calls and about 42,500 triangles.
- **Still different:** no bounced light or soft crevice shading; no painted grain on wood
  and stone; no reflection of the island in the sea; our palms are brighter and larger;
  the reference still has more small objects and its buildings have porches and balconies.
- Not done: no phone test; the Mobile renderer was not run.

## 12 December 2026: the island study, third pass, and the PC "ultra" look (build 40)

The owner asked for the next phase and "100 percent ultra", then sent a flat-shaded low-poly
version of the island and three sheets of single assets (props, foliage, structures). All
five pictures are in `docs/style_refs/` on this machine only.

- **Ultra (PC only):** `style_stage.gd` has an `ultra` switch; `style_ultra.gd` turns on
  shading in crevices, light bounced between surfaces, glow and distance-softened shadows.
  These exist only in the Forward+ renderer, so the browser and the phone never show them.
  A warm upward "bounce" light and two factors that level the brightness between renderers
  work everywhere.
- **Renderers:** a software Vulkan driver (lavapipe, `apt-get install mesa-vulkan-drivers`)
  let the PC and the phone renderers run on the agent's machine for the first time. The
  phone's renderer drew every scene as if in shadow (see `docs/RISKS.md`, risk 3).
- **Models:** stones are four-sided blocks that narrow upwards, in warm greys; palms have
  broader hanging fronds and darker greens; the big house has one roof colour, a porch
  (`prop_porch_a`) and braces under its floor; the water tower has cross braces and a
  ladder; the buoy is red and white. New: `prop_sack_a`, `prop_planks_a`,
  `prop_lantern_a`, `prop_rack_a`. 62 models in all.
- **Scene:** the island is 15 percent larger with the buildings unchanged, the sea is one
  calm blue-grey, the readout moved to `style_readout.gd`.
- **Measured against the low-poly reference** (600 x 600): browser look 17.0 percent
  average difference per channel, ultra 16.0 percent. Against the first, painted
  reference the second pass stood at 18.6.
- **Tried and undone:** enlarging the island by 45 percent and then the buildings by 30
  percent made buildings collide and put plants in the lagoon.
- **Still different:** the layout (our buildings sit further right and the lagoon is
  smaller); the lookout is a closed box where the reference has an open timber frame; no
  vines, nets, cart, basket or rope; foliage is blades where the sheets show leaf fans.
- Not done: no phone test. The asset rule's three rounds were exceeded at the owner's request.

## 13 December 2026: the island rebuilt against the reference (build 41)

The owner sent the first island picture again: "forget everything just recreate this as
accurately as possible". Read as: drop the earlier attempts and layout, keep the project's
rules (Sculta scripts only, flat vertex colours, no third-party assets).

- **Measured first.** `tools/render_model_iso.gd` draws any model at the island camera's
  angle and at a fixed number of pixels per metre, so it can lie beside a crop of the
  reference at the same scale. That showed the earlier buildings were about 45 percent too
  big: the reference is 28 pixels per metre and its main house is about 3.6 by 3 metres.
- **Every island model rebuilt against its crop** by one agent, then checked and corrected
  by a second, independent one (36 agents in all): the three buildings, water tower, crag,
  three palms, rock rim, decking, boardwalk, pergola dock, pier, set pieces, foliage and
  clutter. New models: `env_palm_c`, `env_plant_a`, `env_grass_a`, `prop_boardwalk_a`,
  `prop_pier_a`, `prop_crate_stack_a`, `prop_basket_a`. 69 models in all, all valid.
- **Layout from the picture:** each object's ground pixel was turned into a position on
  the island. The tables moved to `island_places.gd`; the sea and lagoon to `island_water.gd`.
- **Two rounds of critique** by region (four quadrants and the whole picture), each
  followed by fixes.
- **Measured against the reference** (600 x 600): 11.1 percent average difference per
  colour channel in the browser's renderer and 10.9 percent with the PC effects; 15.7 and
  14.4 percent of pixels differ strongly. Build 40 stood at 20.1 and 32.9 against the same
  picture. Cost: 77 draw calls; 34 kinds of model, 100 copies, about 46,700 model triangles.
- **Still different:** the crag is fewer, larger blocks with less foliage; rim stones are
  more uniform and paler; the lagoon is narrower on the left; a dark straight-edged patch
  shows in the sea below the rim; no painted grain or soft crevice shading; less small
  clutter; the water tower is simpler; the umbrella sits a little too far right.
- The two comparison scripts (`look.py`, `scene.py`) are in the session's scratch folder,
  not in the repository, because they are Python and read the reference picture.
- Not done: no phone test; the phone's renderer is still unproven (risk 3).

## Where the project stands after this session

All of the work so far is on the branch `claude/kind-dijkstra-rczcki`. The default branch
`main` holds only the first commit until the owner merges the branch.

Phase 0 is **not** finished, so Phase 1 must not start. Still open, all for the owner:

- **0.1** Install the tools on your own computer (Godot 4.8 now), run `git lfs install`,
  approve the Sculta MCP server, and check the versions.
- **0.2** Read `CLAUDE.md`; confirm the remote is private; set up the weekly backup.
- **0.3** Get the test phone, install the Android tools, create the upload keystore, build the
  `.apk` and run it on the phone.
- (0.4, the Play account and testers, moved to Phase 5 on 11 December 2026.)

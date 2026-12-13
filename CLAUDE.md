# Standing instructions for the agent

This repository holds a low-poly zombie survival game for Android, built in Godot 4.8 with
GDScript. Models are built from scripts with Sculta. The owner works with an AI agent, one small
task at a time. The full plan is `docs/PLAN.md`; if this file and the plan ever disagree, stop
and ask the owner.

## At the start of every session

1. Read this file, `docs/PLAN.md`, and the last three entries of `docs/DEVLOG.md`.
2. Find the current phase and the next unticked task in the plan's "Phase checklists".
3. The owner reviews at milestones, not after every task ("Milestones and reviews" in the
   plan). Inside a milestone, go from task to task without waiting. At a milestone, stop and
   hand over the web page and a review list. Build an `.apk` only when the owner asks for one. Work at most one milestone ahead of the last
   review, and never past an unreviewed gate (M2, M5). Say what is still open and who has to
   do it.

Task labels: \[H\] the human does it, \[A\] the agent does it, \[D\] it needs the real phone.

## Rules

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

## Commands

```
tools/run_tests.sh                  import the project, run every test, do a headless launch
tools/build_assets.sh               install Sculta if needed, self-test it, build every asset
tools/build_assets.sh <name>        build one generator, such as prop_crate_a
tools/export_android.sh debug       APK for the test phone (needs the Android tools)
tools/export_android.sh release     app bundle for Google Play
tools/export_web.sh                 web test build in build/web/ (quick looks only, not performance)
tools/sculta.sh spec                Sculta's language reference (read it before modelling)
tools/sculta.sh spec --topic uv     vertex colours (vcolor) and flat(); not in the plain spec
tools/sculta.sh spec --topic scene  pivot, group and exporting all parts; not in the plain spec
```

- To build one model by hand, use `tools/build_assets.sh <name>`. It puts the shared files from
  `art_src/lib/` in front of the generator and writes `art_out/<name>.glb` and
  `art_out/<name>.png`. Do not run `tools/sculta.sh eval` directly on a file in `art_src/`:
  Sculta reads one file only, so the shared macros are missing, and the output lands wherever
  the command was started.
- `tools/run_tests.sh` also loads every `.gd`, `.tscn` and `.tres` file outside `addons/`, so a
  broken or untyped script fails it even when nothing uses the script yet.

- Godot is found through the `GODOT_BIN` environment variable first, then `godot` on the PATH.
  The locked versions are in `docs/VERSIONS.md`; do not swap in another version.
- Sculta is built into `.tools/` by `tools/setup_sculta.sh` (Rust first, npm as the fallback).
  Always call it through `tools/sculta.sh`. Its MCP server starts through `tools/sculta_mcp.sh`,
  which `.mcp.json` points at.
- Never run `npx sculta-3d`, although Sculta's own skill file suggests it. The package of that
  name on the npm registry is an older build with no vertex colours and no pivots, and it
  prints the same version number.
- Android builds: Godot reads `JAVA_HOME` and `ANDROID_HOME` only the first time it ever runs
  on a computer, and ignores them afterwards. If they were not set then, Godot 4.8 has saved
  its own two folders instead (`java-sdk-17` and `android-sdk` inside Godot's data folder),
  whether or not anything is in them. Set both paths in Godot's Editor Settings (Export,
  Android). `tools/export_android.sh check` says what is missing.
- `tools/export_android.sh release` refuses to build while the package name starts with
  `com.example`. The package name is `com.davidson.game.one`; Google Play never lets it change
  after the first upload.

## Where things are

| Path | What it holds |
| --- | --- |
| `docs/PLAN.md` | The plan and the phase checklists (tick tasks here) |
| `docs/DEVLOG.md` | One dated entry per finished task, newest last |
| `docs/SCOPE_V1.md` | What is and is not in version 1 |
| `docs/PARKING_LOT.md` | Ideas that wait until version 1 is live |
| `docs/DECISIONS.md` | Decisions and why they were made |
| `docs/RISKS.md` | Known risks and what would trigger a fallback |
| `docs/VERSIONS.md` | The exact tool versions this project is locked to |
| `docs/STYLE_BIBLE.md` | The look as checkable rules, shown in the style target scene (waiting for the owner's approval), and the island study |
| `docs/ISLAND_STUDY_FINDINGS.md` | What recreating the island reference taught: measurements, model and scene rules, renderer findings |
| `docs/ART_DIRECTION.md` | The look the owner wants: camera, shapes, colour and light |
| `docs/CHARACTERS.md` | The modular character system and how to add a piece or an archetype |
| `docs/RESEARCH_NOTES.md` | What was read on the owner's request, and what the project takes from it |
| `game/` | The Godot project (scenes, scripts, autoload, assets, tests) |
| `art_src/`, `art_out/` | Sculta generator scripts and what they produce |
| `tools/` | The shell scripts above |

## When a task is finished

1. `tools/run_tests.sh` passes, including its headless launch.
2. Write the exact steps the owner should use to test the task.
3. Raise the number in `game/scripts/build_info.gd`. It is shown at the top of the screen, so
   the owner can tell which version a browser is really running.
4. Add a dated entry to `docs/DEVLOG.md` and tick the task in `docs/PLAN.md` once its group's
   "done when" check passes.
5. Suggest a commit message. On the owner's computer, commit only when the owner asks. In a
   cloud session the machine is thrown away afterwards, so commit and push to that session's
   branch before finishing. Then bring `main` up to date with the same commits (the owner asked
   for this on 11 December 2026): the web test page is rebuilt from `main`.

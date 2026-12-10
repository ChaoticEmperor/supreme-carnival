# Decisions

Each entry says what was decided, why, and who decided. Newest last. When a decision changes,
add a new entry instead of rewriting the old one.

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
  (WebAssembly) build is used instead, as the owner asked. Both come from the same commit and
  produced identical model files in our tests.
- **Integrations:** command line, MCP server, and Sculta's skill file.
- **Where the configuration lives:** this repository (`.mcp.json`, `.claude/skills/sculta/`).
- **Unit:** metres.

### 3. Sculta is locked to one commit, not to a version number (agent)

The version tag `v0.4.6` is older than the project's rename and does not build, and the npm
registry package with the same version number is an older build. So `tools/setup_sculta.sh`
installs exactly commit `739a894`, checks that vertex colours work, and never touches the
PATH. Everything calls Sculta through `tools/sculta.sh`.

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
  `MultiMesh` per body part.

The trial code is not in the repository. It is rebuilt properly in Phase 2.

### 7. Collision parts are named `<asset>_colonly`, visible parts `<asset>_mesh` (agent, tested)

Godot only reads the ending from a part's name with an underscore. A hyphen or a Sculta group
name does nothing. If the visible part has the plain asset name, Godot renames it, so it gets
the ending `_mesh`.

### 8. Android minimum API is 24, not 23 (forced by Godot; owner to confirm)

Godot 4.7.2 stops with "Min SDK cannot be lower than 24". Both export presets use 24, the
lowest value that works. This is listed under "Open decisions" in the plan.

### 9. Untyped GDScript is an error (agent)

`project.godot` sets `debug/gdscript/warnings/untyped_declaration` to "error", so a variable,
parameter or return value without a type stops the script from loading and `tools/run_tests.sh`
fails. This enforces rule 7. Godot does not apply it to `addons/`.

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

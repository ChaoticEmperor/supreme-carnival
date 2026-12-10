# Risks

Known risks, what would show that one has come true, and what to do then. The two big risk
gates (50 zombies on the phone, one animated zombie made by script) are in `docs/PLAN.md`
under "Hard problems and chosen approaches"; this file holds the smaller ones found while
working.

Last updated: 11 December 2026.

| # | Risk | How we would notice | What to do then |
| --- | --- | --- | --- |
| 1 | **No Android build has been made yet.** The export presets were only checked up to the point where Godot starts Gradle. Signing, the finished `.apk` and `.aab`, and running on a phone are untested. | `tools/export_android.sh debug` fails on the owner's computer | Run `tools/export_android.sh check` and fix what it lists. If Gradle itself fails, bring the log to the agent as its own task |
| 2 | **Godot remembers empty Android paths.** If Godot ran on a machine before Java and the Android SDK were installed, it saves empty paths and then ignores `JAVA_HOME` and `ANDROID_HOME`. | The export says Java or the SDK is missing although both are installed | Set both paths in Godot: Editor Settings, Export, Android |
| 3 | **The Mobile renderer has not been seen running.** The agent's machine has no graphics card driver for it, so every picture and draw-call count so far comes from the Compatibility (OpenGL) renderer. | The first phone build looks wrong or is slow | Compare with the Compatibility renderer on the phone, as the plan already asks once per phase |
| 4 | **Vertex colours may look too dark.** In the trial, colours from Sculta came out darker in Godot until an import script converted them. This was measured on the Compatibility renderer only. | The first real asset looks darker in the game than in Sculta's preview | Keep the colour conversion in the import script and check one colour by eye on the phone in Phase 2 |
| 5 | **Sculta is young and changes fast.** Its version tag and its npm registry package did not match the code we use. | A newer Sculta gives different files, or a script stops working | Stay on the locked commit. Try a newer one only on a Git branch, and compare the output files |
| 6 | **Sculta has no skeletons, animation or textures.** Characters depend on our own Godot build script (see `docs/DECISIONS.md`, decision 6). The trial worked, but only for one simple zombie and two clips. | Phase 2: the zombie cannot be built, or its animation looks robotic | The plan's fallbacks: toy-figure style; far zombies as `MultiMesh` parts; fewer zombies |
| 7 | **Vertex colours are lost when Sculta joins shapes** with its `add` operation. | A model comes out with missing colours | Colour after joining, or keep differently coloured pieces as separate parts. The Phase 2 validator must check that every face has a colour |
| 8 | **Git LFS has not been used yet.** `.gitattributes` sends `.png`, `.wav`, `.ogg` and `.glb` to LFS, but no such file has been committed, so a push with LFS files is untested. | The first push with a model or picture fails | Check that Git LFS is installed and that the remote allows LFS; ask the agent if it still fails |
| 9 | **Nothing was tested on Windows or macOS.** All scripts were run on Linux only. On Windows they need Git Bash. On macOS there is normally no `timeout` command, so a stuck test would wait forever. | A script in `tools/` fails on the owner's computer | Bring the exact message to the agent as its own task |
| 10 | **The package name is a placeholder** (`com.example.untitledzombiegame`). Google Play never lets it change after the first upload. | It is still the placeholder when Phase 5 starts | Choose the real name together with the game title and change it in both export presets |
| 11 | **Minimum Android version.** Godot forced API 24 instead of the plan's 23, and it may warn that the Mobile renderer wants a newer minimum. | Godot prints a "Min SDK" warning on the first real export | Decide with the owner; see "Open decisions" in the plan |
| 12 | **Licences of the tools.** Sculta is GPL-3.0-or-later and GUT is MIT. Neither is shipped inside the game. The file `.claude/skills/sculta/SKILL.md` is a copy of Sculta's own file and stays under Sculta's licence. | The repository is made public, or a tool's code ends up inside the game | Keep tools out of the export (both presets already leave out tests and GUT). If the repository goes public, keep the licence notices |
| 13 | **Draw-call budget.** In the trial, 50 skinned zombies cost 221 draw calls with shadows (55 without), against the plan's budget of 120. Drawn as `MultiMesh` parts they cost 81 (20 without shadows). Measured on the Compatibility renderer. | Gate 2 fails on the phone | Zombies without shadows, or `MultiMesh` parts for far zombies, as the plan describes |

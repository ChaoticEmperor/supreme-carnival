# supreme-carnival

A low-poly zombie survival game for Android: scavenge an abandoned village by day, hold out
against the horde at night. Built in Godot 4.8 with GDScript; every model is built from a
script with Sculta. The game has no title yet.

## Start here

| Read | For |
| --- | --- |
| `docs/PLAN.md` | The full plan and the task checklists |
| `docs/DEVLOG.md` | What has been done so far, and how to test it |
| `CLAUDE.md` | The standing rules for the AI agent |
| `docs/VERSIONS.md` | The exact tool versions to install |

## Commands

Run these from the top folder of the repository (on Windows, in Git Bash).

```
tools/run_tests.sh             import the project, run every test, start the game briefly
tools/build_assets.sh          install Sculta if needed, check it, build every model
tools/build_assets.sh <name>   build one model, such as prop_crate_a
tools/export_android.sh check  say what the Android build still needs
tools/export_android.sh debug  build the .apk for the test phone
```

Godot is found through the `GODOT_BIN` environment variable first, then as `godot` on the PATH.

Until the owner merges it, the work is on the branch `claude/kind-dijkstra-rczcki`; `main`
holds only the first commit. Clone with
`git clone --branch claude/kind-dijkstra-rczcki <repository address>`, and run
`git lfs install` once on each computer.

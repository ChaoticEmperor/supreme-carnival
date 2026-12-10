# Locked versions

These are the exact tool versions this project is built with. Do not swap one for another
version without a Git branch and a line in `docs/DECISIONS.md`.

Checked on 11 December 2026 on the cloud machine the agent worked on (Linux). The owner's own
computer still needs the same check: see task 0.1 in `docs/PLAN.md`.

## Locked by files in this repository

| Tool | Version | Where it is locked |
| --- | --- | --- |
| Godot | 4.7.2 stable, Standard build. `godot --version` prints `4.7.2.stable.official.ed1daf0bf` | `tools/godot_env.sh` warns about any other version |
| Sculta | 0.4.6, commit `739a894047181249f900253cc953dec98a517fd4` of `wrong-nebula/sculta` | `tools/setup_sculta.sh` |
| GUT (test framework) | 9.7.1, commit `aeb5d4f3f7f0a6c9b5e178876d6c99b791fda605` of `bitwes/Gut` | Copied unchanged into `game/addons/gut/` |
| Android target API | 36 | `game/export_presets.cfg` |
| Android minimum API | 24 (Godot 4.7.2 refuses anything lower) | `game/export_presets.cfg` |
| Android architecture | arm64-v8a only | `game/export_presets.cfg` |

Sculta's version number alone is not enough. The package `sculta-3d` on the npm registry also
prints 0.4.6 but is an older build without vertex colours and pivots. Only the commit above is
the locked version, and `tools/setup_sculta.sh` checks for it.

## Wanted by Godot 4.7.2 for Android builds

These come from Godot's own Android build template. None of them has been used for a real
build yet (see `docs/RISKS.md`).

| Tool | Version |
| --- | --- |
| Java (OpenJDK) | 17 or newer |
| Android SDK platform | `platforms;android-36` |
| Android SDK build-tools | `build-tools;36.1.0` |
| Android SDK platform-tools | latest |
| Android NDK | 29.0.14206865 is named by the template; whether a plain export needs it is not known yet |
| Gradle | 8.11.1, downloaded by the build template itself |
| Godot export templates | 4.7.2 stable, the same version as the editor |

## What the agent's machine had

For reference only. These are not requirements.

| Tool | Version |
| --- | --- |
| Rust (`cargo`) | 1.97.0, used for the native Sculta build |
| Node.js / npm | 22.23.5 / 10.9.9, used to test the npm fallback (18 or newer is enough) |
| Java | OpenJDK 21.0.13 |
| Git / Git LFS | 2.43.0 / 3.4.1 |
| Bash | 5.2.21 |

## The owner's computer

Fill this in when the tools are installed (task 0.1).

| Tool | Version found | Date |
| --- | --- | --- |
| Godot | | |
| Rust or Node.js | | |
| Git / Git LFS | | |
| Java | | |
| Android SDK platform / build-tools | | |

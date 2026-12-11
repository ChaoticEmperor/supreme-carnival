# Locked versions

These are the exact tool versions this project is built with. Do not swap one for another
version without a Git branch and a line in `docs/DECISIONS.md`.

Checked on 11 December 2026 on the cloud machine the agent worked on (Linux). The owner's own
computer still needs the same check: see task 0.1 in `docs/PLAN.md`.

## Locked by files in this repository

| Tool | Version | Where it is locked |
| --- | --- | --- |
| Godot | 4.8 stable, Standard build. `godot --version` prints `4.8.stable.official.6b1d9928d` | `tools/godot_env.sh` warns about any other version |
| Sculta | 0.4.6, commit `739a894047181249f900253cc953dec98a517fd4` of `wrong-nebula/sculta` | `tools/setup_sculta.sh` |
| GUT (test framework) | 9.7.1, commit `aeb5d4f3f7f0a6c9b5e178876d6c99b791fda605` of `bitwes/Gut` | Copied unchanged into `game/addons/gut/` |
| Android target API | 36 | `game/export_presets.cfg` |
| Android minimum API | 29, Android 10 (the owner's choice; Godot 4.8 refuses anything below 24 and expects 29 for the Mobile renderer) | `game/export_presets.cfg` |
| Android architecture | arm64-v8a only | `game/export_presets.cfg` |

Sculta's version number alone is not enough. The package `sculta-3d` on the npm registry also
prints 0.4.6 but is an older build without vertex colours and pivots. Only the commit above is
the locked version. `tools/setup_sculta.sh` installs exactly that commit, checks that vertex
colours and pivots work (the older build fails that), and records the commit in
`.tools/sculta/installed_commit.txt` (or `.tools/sculta-npm/installed_commit.txt`). When the
commit in the script changes, it installs again by itself; deleting `.tools/` by hand is not
needed. `tools/sculta.sh` and the MCP launcher only start an install that passed these checks.

Godot moved from 4.7.2 (`4.7.2.stable.official.ed1daf0bf`) to 4.8 on 11 December 2026; see
`docs/DECISIONS.md`, decision 14. There was no 4.8.1 on that day.

## Wanted by Godot 4.8 for Android builds

These were read in Godot's source code at the tag `4.8-stable`. None of them has been used for
a real build yet (see `docs/RISKS.md`).

| Tool | Version |
| --- | --- |
| Java (OpenJDK) | 17 or newer |
| Android SDK platform | `platforms;android-36` |
| Android SDK build-tools | `build-tools;36.1.0` |
| Android SDK platform-tools | latest (must contain `adb`) |
| Android SDK command-line tools | `cmdline-tools;latest` |
| Android NDK | 29.0.14206865; Godot's source treats it as optional, like CMake 3.22.1 |
| Gradle | 8.14.5, downloaded by the build template itself (Godot 4.7.2 used 8.11.1) |
| Android Gradle plugin | 8.13.2 |
| Godot export templates | 4.8 stable, the same version as the editor (folder name `4.8.stable`) |

Godot 4.8 refuses to export unless the SDK folder holds all four of: `platform-tools`,
`build-tools/36.1.0`, `platforms/android-36` and `cmdline-tools/latest`.
`tools/export_android.sh check` lists each one that is missing.

**Where Godot 4.8 looks for Java and the SDK.** The first time Godot ever runs on a computer
it reads the `JAVA_HOME` and `ANDROID_HOME` variables and saves them in its Editor Settings.
If they are not set at that moment, it saves two folders of its own instead and ignores the
variables from then on:

- `<Godot data folder>/java-sdk-17`
- `<Godot data folder>/android-sdk`

The Godot data folder is `~/.local/share/godot` on Linux (seen here), and by Godot's rules
`~/Library/Application Support/Godot` on macOS and `%APPDATA%\Godot` on Windows (not run
here). This is not the folder Android Studio installs into. So either install into Godot's
folders or set both paths by hand: Editor > Editor Settings > Export > Android.

Godot 4.8's editor also has an "Android SDK Manager" that offers to download Java 17 and the
Android SDK into those two folders. This was read in Godot's source and has not been tried.

## What the agent's machine had

For reference only. These are not requirements.

| Tool | Version |
| --- | --- |
| Rust (`cargo`) | 1.97.0, used for the native Sculta build |
| Node.js / npm | 22.23.5 / 10.9.9, used to test the npm fallback (18 or newer is enough) |
| Java | OpenJDK 21.0.13 |
| Android SDK | platform-tools, build-tools 36.1.0, platform android-36, command-line tools, in `/opt/gamedev/android-sdk` (no NDK, no CMake; the debug build did not need them) |
| Godot export templates | 4.8.stable, Android files only |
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

## Tools used only for looking at assets

| Tool | Version | Where it is fixed |
| --- | --- | --- |
| `<model-viewer>` (Google, Apache 2.0) | 4.4.0, loaded from `unpkg.com` by the catalogue page; never part of the game | `tools/build_catalogue.sh` |

# art_src: where the 3D models come from

Every model in the game is built by a small script, never by hand. The scripts are
written for **Sculta**, a modelling tool that runs without a window. A script that
builds one model is called a **generator**. Because the generator is a text file in
Git, the model can be rebuilt exactly, at any time, with the same Sculta build.

## What is in this folder

| Path | What it is |
| --- | --- |
| `<name>.sculta` | One generator per model. |
| `lib/` | Shared pieces that every generator can use: `asset_lib.sculta` (defaults and helper macros) and `palette.sculta` (every colour a model may use). |
| `specs/` | One short description per model, `specs/<name>.md`, written before the generator. |
| `selftest/` | A 1 metre cube that the build uses to check that the tools work. |
| `anim/` | Pose tables, one per animation clip. Empty until Phase 2. |

## Naming

A generator is named `category_name_variant.sculta`, in lower case with underscores:

- `prop_crate_a.sculta` (a prop)
- `bld_house_small_a.sculta` (a building)
- `chr_zombie_base.sculta` (a character)

The file name is the model's name everywhere: `art_out/prop_crate_a.glb`,
`art_out/prop_crate_a.png`, `art_src/specs/prop_crate_a.md`.

## How to build

From the top folder of the repository:

```
tools/build_assets.sh                 builds every model
tools/build_assets.sh prop_crate_a    builds only art_src/prop_crate_a.sculta
```

It needs no preparation. On its first run it installs Sculta into the ignored folder
`.tools/` (about 2 minutes with Rust, a few seconds with Node.js). Then it:

1. builds the self-test cube and checks it,
2. builds every `art_src/*.sculta` generator, with the files in `lib/` put in front of it.

It stops with an error message if anything fails. A model that is not a closed solid
is refused (Sculta's strict mode); that check is never switched off. Strict mode does not
notice a model made of loose pieces, and it does not notice a face that lost its colour
(such a face comes out white). The Phase 2 validator has to check both.

Only one build can run at a time in one copy of the repository. If a model in `art_out/`
has no generator any more, the build prints a note; delete the model and its picture by
hand if the model is gone.

The preview picture shows every named part. A collision part that encloses the model
hides it. Leaving such parts out of the picture is a Phase 2 task.

## Where the output goes

| Path | What it is | In Git? |
| --- | --- | --- |
| `art_out/<name>.glb` | The model, ready for Godot | Yes |
| `art_out/<name>.png` | A preview picture with four views (front, right, top, angled) | Yes |
| `build/asset_reports/<name>.json` | Sculta's report: triangle count, size, closed or not | No |
| `build/asset_work/<name>.sculta` | The generator joined with `lib/`, exactly as Sculta read it. Error line numbers refer to this file. | No |
| `build/asset_selftest/` | The self-test cube and its report | No |

## Conventions

- Units are metres. In Sculta the Z axis points up; the exported `.glb` is Y up, which
  is what Godot expects.
- Props have their origin at the bottom centre (`pivot("base")`).
- Models are faceted (`flat()`) and coloured with vertex colours (`vcolor(...)`). There
  are no textures. Put `vcolor` after the last operation that changes the shape (`add`,
  `cut`, `bevel` and others throw the colours away without a warning).
- `tools/sculta.sh spec --topic uv` explains `vcolor` and `flat()`;
  `tools/sculta.sh spec --topic scene` explains `pivot` and `group`. The plain
  `tools/sculta.sh spec` leaves them out.
- A helper shape whose name starts with `_` is not exported.

## Running Sculta by hand

To build one of the game's models, use `tools/build_assets.sh <name>` as shown above. It
puts the files from `lib/` in front of the generator. Sculta reads one file only, so
running it directly on a generator fails as soon as the generator uses something from
`lib/`.

For anything else, go through the project's own launcher, which uses the exact Sculta
version this project is locked to:

```
tools/sculta.sh eval --scene --render build/try.png art_src/selftest/pipeline_check.sculta
```

Sculta does not create folders. `build/` exists after `tools/build_assets.sh` or
`tools/run_tests.sh` has run once.

Do not use `npx sculta-3d`. The package of that name on the npm registry is an older
build that lacks vertex colours and pivots, although it prints the same version number.

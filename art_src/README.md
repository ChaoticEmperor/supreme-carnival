# art_src: where the 3D models come from

Every model in the game is built by a small script, never by hand. The scripts are
written for **Sculta**, a modelling tool that runs without a window. A script that
builds one model is called a **generator**. Because the generator is a text file in
Git, the model can be rebuilt exactly, at any time, on any machine.

## What is in this folder

| Path | What it is |
| --- | --- |
| `<name>.sculta` | One generator per model. None exist yet: models start in Phase 2. |
| `lib/` | Shared pieces (colours, helper shapes) that every generator can use. |
| `specs/` | One short description per model, `specs/<name>.md`, written before the generator. |
| `selftest/` | A 1 metre cube that the build uses to check that the tools work. |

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
tools/build_assets.sh
```

It needs no preparation. On its first run it installs Sculta into the ignored folder
`.tools/` (about 2 minutes with Rust, a few seconds with Node.js). Then it:

1. builds the self-test cube and checks it,
2. builds every `art_src/*.sculta` generator, with the files in `lib/` put in front of it.

It stops with an error message if anything fails. A model that is not a closed solid
is refused (Sculta's strict mode); that check is never switched off.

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
  are no textures.
- A helper shape whose name starts with `_` is not exported.

## Running Sculta by hand

Always go through the project's own launcher, which uses the exact Sculta version this
project is locked to:

```
tools/sculta.sh eval --scene --render build/try.png art_src/prop_crate_a.sculta
```

Do not use `npx sculta-3d`. The package of that name on the npm registry is an older
build that lacks vertex colours and pivots, although it prints the same version number.

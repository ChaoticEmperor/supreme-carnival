# Modular characters

How villagers and zombies are put together from one kit, and how to add to it. Built on the
owner's request of 11 December 2026 (decision 31).

## The pieces

| What | Where | What it does |
| --- | --- | --- |
| The part kit | `art_src/chr_kit_base.sculta` (model `chr_kit_base`) | Every body part and every optional piece, in one model, in the rest pose |
| `CharacterKit` | `game/scripts/characters/character_kit.gd` | Reads the kit once: the 15 bones, their joints, one mesh per part |
| The rules | `game/assets/characters/archetypes.json` | Which pieces and colours each archetype may have |
| `CharacterGenerator` | `game/scripts/characters/character_generator.gd` | Archetype and seed in, a "look" out (pieces and colours). Same seed, same character |
| `PoseAnimations` | `game/scripts/characters/pose_animations.gd` | Turns the pose tables into one shared Godot animation library |
| `ModularCharacter` | `game/scripts/characters/modular_character.gd` | One character: its own `Skeleton3D`, a `BoneAttachment3D` per bone, the parts, an `AnimationPlayer` |
| `ModularHordeView` | `game/scripts/horde/modular_horde_view.gd` | Draws the horde of modular zombies in batches: one draw call per kind of part, each copy in its own colour |
| `SkeletonHordeView` | `game/scripts/horde/skeleton_horde_view.gd` | Draws the same horde as one `ModularCharacter` per zombie (kept for measuring) |
| `HordeViews` | `game/scripts/horde/horde_views.gd` | Swaps between the box, modular and skeleton views (debug button) |

## The skeleton

Fifteen bones: hips; chest; head; and for each side upper arm, lower arm, hand, upper leg,
lower leg, foot. Hands and feet are bones of their own so that a long sleeve can end at a
skin-coloured hand and trousers at a shoe. Every part is rigid: it hangs from one bone and
turns with it; nothing bends.

## How a character gets its colours

Each part has one colour. The file `archetypes.json` gives every part a **role** (skin, shirt,
trousers, shoes, hat, jacket ...), and the generator picks one colour per role. Two roles are
worked out: `upper_sleeve` is the jacket's colour if a jacket is worn, else the shirt's;
`sleeve` (the forearm) is the same, or skin if the shirt has short sleeves. A zombie gets a
zombie skin and darker clothes.

## To add a piece (a hat, a jacket, a beard ...)

1. In `art_src/chr_kit_base.sculta`, add a part named `chr_kit_base_mesh_<bone>__<piece>`,
   modelled where it sits in the rest pose, with its `pivot` at that bone's joint (use
   `k_on_head`, `k_on_chest` or `k_on_hips`). Run `tools/build_assets.sh chr_kit_base`.
2. In `archetypes.json`, give it a role under `"roles"`: `"head__hat_helmet": "hat"`.
3. List it in a slot of every archetype that may wear it.

No new model, skeleton or animation is needed. The tests fail if a listed piece is missing
from the kit or a kit piece has no role.

## The player

The player is the archetype `woodcutter`, marked `"player": true` so that no zombie is one.
`PlayerView` builds him as a `ModularCharacter` (a real skeleton; there is only one of him)
and plays `player_idle`, `player_run`, `player_axe`, `player_hit` and `player_death`.

## To add an archetype

Add an entry under `"archetypes"`: `sleeves` (a list to pick from: `"long"`, `"short"`),
`slots` (for each slot, a list of choices; each choice is a list of pieces, and `[]` means
nothing), and `colours` (for each role, a list of colours; a role left out uses the shared
list at the top of the file). Listing a choice twice makes it twice as likely.

## What it costs

50 zombies on screen, draw calls counted in the web build on this server, frames per second
on the owner's phone in the browser:

| Debug button | How it is drawn | Draw calls | Owner's phone |
| --- | --- | --- | --- |
| `ZOMBIES: BOX` | Box zombies, one batch per body part | 120 to 190 | 60 |
| `ZOMBIES: MODULAR` (the default since build 30) | Modular zombies, one batch per kind of part | 281 | 60 |
| `ZOMBIES: SKELETONS` | Modular zombies, a skeleton and about 20 parts each | 2,252 | 36 to 45 |

The batched view gives up nothing in looks: the same kit, archetypes, seeds, colours and
animations. It does not use `Skeleton3D`; it cuts the poses into frames once, as the box
horde does. `ModularCharacter` (with a real skeleton) remains for single characters such as
the player.

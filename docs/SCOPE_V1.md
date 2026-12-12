# Version 1 scope

This is the scope of the first release, copied from "The game" in `docs/PLAN.md`. A request
that is not covered here goes into `docs/PARKING_LOT.md` and is not built until version 1 is
live on Google Play.

## The game

A low-poly survival game for Android: scavenge an abandoned village for ammo and medkits during the day, then hold out against a zombie horde at night. Surviving three nights wins the map.

**Core loop**

1. Day (about 3 minutes): explore the village, pick up ammo and medkits, read story notes.
2. Dusk warning: 20 seconds to reach a spot the player can defend.
3. Night (about 2 minutes): the horde spawns at the map edges and chases the player.
4. Dawn: surviving zombies burn off, and the next day starts with a bigger horde.
5. The run ends when the player dies or survives night three.

The timings are starting values, stored in one balance resource and tuned during playtesting.

**In version 1**

- Platforms (owner, 12 December 2026, decision 32): Android first, at 60 frames per second on phones; also PC and macOS on itch.io, same assets, higher settings

- One map: a village of 8 to 10 buildings on a ground of roughly 100 by 100 metres
- One player character, one pistol, one melee attack
- One zombie type with two colour and shape variants, up to 50 on screen (widened by the owner on 11 December 2026 to modular villager zombies of several archetypes, decision 31)
- Three pickups: ammo, medkits, story notes
- Day and night cycle with a lighting and music change
- Five story notes, plus a short text intro and ending
- Touch controls, with keyboard and mouse for testing on PC
- Main menu, pause, settings, results screen, and a saved best result
- Every model, animation, texture, sound, music track, and interface graphic made by us
- A free download with no ads and no purchases

**Not in version 1**

- Open world or travel between areas
- Extra biomes, weather, rivers, mountains, or a city
- Building interiors, except one optional barn
- Vehicles the player can drive, crafting, base building, or an inventory screen
- Extra weapons or zombie types
- Cutscenes, voice acting, or non-player characters
- Multiplayer
- Analytics, ads, or in-app purchases (the one-time unlock arrives with the first expansion)
- Any third-party asset: no asset packs, animation libraries, sample packs, or model generators

**Naming and originality**

The game takes its mood from Days Gone and Project Zomboid, but uses none of their names, characters, creature names, or distinctive designs.

# chr_kit_base

The part kit for modular characters: villagers and the zombies they became. It is not one
character but every piece a character can be put together from, in one file, all standing
in the rest pose (straight, arms hanging).

The look: slim, slightly tapered boxes with a head and hands a little larger than life;
clothes in layers (an open jacket over a shirt, a tie, an apron, a belt); the face is only a
dark brow. Each piece has one colour, and the game gives it that colour from the
character's own palette, so the colours in this file are only defaults.

- Body, 15 parts, one per bone: hips, chest, head, and for each side upper arm, lower arm,
  hand, upper leg, lower leg, foot.
- On the head: brow, beard, short hair, long hair, straw hat, police cap, soft cap.
- On the chest: open jacket, tie, badge, apron bib, backpack.
- On the hips: belt, apron skirt.

A piece is named `<bone>__<piece>` and has its origin at that bone's joint. To add a piece,
see `docs/CHARACTERS.md`. It faces -Y in Sculta, which is +Z in Godot.

Written by the agent on 11 December 2026.

```
size: 0.68 x 0.62 x 1.86
size_tolerance: 0.08
tris_max: 2600
```

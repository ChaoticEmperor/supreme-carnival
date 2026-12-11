# chr_zombie_base

The ordinary zombie: a villager who turned. About 1.8 metres tall, a little stooped, with a
big blocky head so it reads from the game's high camera. Sickly green skin on the head and
the bare forearms, dark hair seen from above, a torn grey-purple shirt and darker trousers.
No face: at this camera distance a face would only be noise.

It is built as eleven separate rigid parts, one per bone, each with its origin at its joint,
so Godot can pose them without any skinning: hips, chest, head, and for each side an upper
arm, a lower arm with the hand, an upper leg, and a lower leg with the foot. The parts
overlap a little at the joints so no gap opens when a limb bends. It faces -Y in Sculta,
which is +Z in Godot.

Written by the agent on 11 December 2026.

```
size: 0.72 x 0.36 x 1.82
size_tolerance: 0.06
tris_max: 1500
```

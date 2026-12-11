# Pose tables

One file per animation clip. A clip is a short list of key poses; the game eases between
them. `tools/build_assets.sh` copies these files into `game/assets/anim/`.

```
{
  "length": 1.2,          seconds
  "loop": true,           a looping clip returns to its first pose at the end
  "keys": [
    { "t": 0.0,           when this pose is reached, in seconds
      "rot": { "chest": [16, 0, 5] },     bone: turn in degrees round X, Y, Z
      "pos": { "hips": [0, -0.03, 0] } }  bone: shift in metres (used for the hips' bob)
  ]
}
```

Bones are the part names of the character model without the model's name: `hips`, `chest`,
`head`, `left_upper_arm`, `left_lower_arm`, `left_upper_leg`, `left_lower_leg`, and the same
with `right_`. Turns are measured from the rest pose (standing straight, arms hanging), in
the character's own directions in Godot: +X is the character's left, +Y is up, +Z is
forward. A negative X turn swings a hanging arm or leg forward. A bone that a key pose does
not name keeps easing between the poses that do name it.

# People

Lane `claude/prod-people`. Everybody in the game, from the hero to the villagers, has a body and a face of their own, cut in
flat planes like Bramble and the village. Sheet: `concept.png`. Rules: `docs/STYLE_RULES.md` section 15.

## What changed

1. **Faces.** Bone (jaw, brow, nose, cheek), age, hair and eyes tell people apart; named people have faces written down in
   `game/people/data/named_faces.json`. Two or three clean tones, closed lips at rest, warm skin in blue shade.
2. **Bodies** (`game/rig/rig_physique.gd`). 6 to 6.5 heads, legs about 47 % of the height, fingertips at mid-thigh, left and
   right the same numbers, children by their own table. Bone names, parents and axes are as they were.
3. **Clothes.** Collars lie on the neck; sleeves run out of the shoulder; tunics have a yoke, side panels or a placket.
   Belts, buckles, beads, buttons and badges grow from the cloth under them.
4. **Hair** in flat locks with a parting. Beards, kerchiefs, hats and helmets sit on the skull.
5. **Hands** close on what they hold. First person shows the hero's own hands and sleeves; an empty left hand hangs open.
6. **Inn regulars** have their own looks and sit with their arms down (they were posed as if falling).
7. **The watch** carry the armoury's ash spear instead of a pole thicker than a fist.
8. **Riding**: the legs were solved again for the new thigh and shin.

Old saves, creator choices and descriptions work unchanged. `FigureModel.enabled = false` brings the old parts back.

## The extension (`gdx_figure/`)

A body is about a hundred shapes cut into a grid of 1/64 m, which GDScript cannot do while a village walks in: the C++
sculptor takes about 0.1 s a person on a worker thread. Build, in Linux or WSL: `bash gdx_figure/build.sh windows` (or
`linux`), with `GODOT_CPP` at a godot-cpp checkout. Both Windows builds, debug and release, are committed in `game/bin/`. No
Linux build has been made or tried yet; without one, people fall back to the old coarse parts and the game and its tests
still run.

## Cost

COST_TABLE

## Gates

GATES_TABLE

## Frames

FRAMES_TABLE

## Not done

NOT_DONE

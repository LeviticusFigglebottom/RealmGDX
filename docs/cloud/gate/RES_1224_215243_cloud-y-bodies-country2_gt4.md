# Result 1224_215243_cloud-y-bodies-country2_gt4 (final)
- branch: claude/cloud-y-bodies-country; run on ecd31571; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

Superseded by 1224_220134_cloud-y-bodies-country3 (a205dee8); nothing of it ran to an end here.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_bodies_stand_part_1 | - | RED (exit -15) | 493 | 4.2 | 0 | - | ecd31571 |

test_place_bodies_stand_part_1, the failing lines:
```
PASS BS2 natural_arch on foot by day  [3.0 m short, '[@interact] Pass beneath the stone arch']
PASS BS8 natural_arch planted: before any act none is told  [94a6792481cedc7e]
    TOAST [d2 10:14] The birds have gone to ground, and the cloud piles up. Thunder soon.
PASS BS3 natural_arch ritual done at the thing, and seen  [0.7 m short, '[@interact] Walk through the arch and say a name out loud' (his words: 'Walk through the arch and say a name out loud') | The name echoes back, softer. (Fair meeting: keepers ask you a little less today.) | changed true]
PASS BS3 natural_arch rest done at the thing, and seen  [0.7 m short, '[@interact] Sit a while and rest' (his words: 'Sit a while and rest') | You sit until your breath is slow. Your hurts ache less. | changed true]
PASS BS11 natural_arch at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the natural arch' -> '[@interact] Dismount at the natural arch', 0.0 m/s]
PASS BS9 natural_arch from the saddle he reads where he is  ['[@interact] Dismount at the natural arch']
    HITCH 1663 ms at d2 10:26 ()
    TOAST [d2 10:26] Journey saved.
region settlement hamlet_1 "Fenarbrook" at (540, 100): cloth, street round fold, 13 buildings, hearthfolk, chalk_downs
region settlement hamlet_2 "Uliamund" at (0, 620): fish, ring round well_square, 24 buildings, hearthfolk, steppe
region settlement hamlet_3 "Evorias" at (-580, 300): grain, green round green, 11 buildings, hearthfolk, blossom_vale
```

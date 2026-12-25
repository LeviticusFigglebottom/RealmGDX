# Result 1225_041217_creatures_gt3 (final, 04:44 UTC, by GT3)
- branch: claude/prod-creatures-bodies @ f36351e50; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_place_bodies (lane=cr): 83 of 84; it compiles again and dragon_skeleton is whole.** Left is the row known from 6bb04a5d: PB13 bone_pit, "twenty seeds are twenty places": 4 of 190 pairs are one plan (most alike 0.91, on average 0.33).

test_beast_places, test_beast_lairs and test_place_bodies_walk (lane=cr): green.

**test_place_bodies_stand, seven kinds, country on: 52 of 54, the two reds GT6 has on 6bb04a5d, to the metre.** fossil_bed: he stops 8.2 m short of "Pay your respects" and 10.2 m short of "Dig for grave goods"; "Read the stones" he reaches. What stops him is being measured (row probe_fossil).

4 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: probe_fossil.run2, test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_fossil.run2 | PASS | 199 | 4.3 | 1 |
| probe_fossil_in_the_snows.run2 | **red** | 223 | 4.3 | 0 |
| test_beast_lairs | PASS | 45 | 3.0 | 2 |
| test_beast_places | PASS | 66 | 2.8 | 2 |
| test_place_bodies_lane_cr | **red** | 119 | 2.9 | 2 |
| test_place_bodies_stand | **red** | 802 | 4.8 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 62 | 2.7 | 2 |

probe_fossil_in_the_snows.run2:
```
PASS BS3 dragon_skeleton rob done at the thing, and seen  [0.6 m short, '[@interact] Dig for grave goods' (his words: 'Dig for grave goods') | You break a shard of dragon bone from the end of a rib. Far off, something calls once. Crows follow you for a while. (Ill omen: trouble on the road is more likely to find you.) | changed true]
PASS BS3 dragon_skeleton respects done at the thing, and seen  [0.7 m short, '[@interact] Pay your respects' (his words: 'Pay your respects') | You walk the whole length of it, from the tail to the empty eye. It takes a while. (Ancestors' nod: trouble on the road is less likely to find you.) | changed true]
    TOAST [d1 15:25] A grey curtain of rain hangs over the grass steppe ahead.
PASS BS3 dragon_skeleton read done at the thing, and seen  [0.7 m short, '[@interact] Read the stones' (his words: 'Read the stones') | A ribcage big enough to camp in. Cultists have scratched marks on the vertebrae. You learn of the hedge-bank warren, about 160 m west of here. It is on your map now. | changed true]
  [d1 15:30 +30m] (357,20) Prismwaste |  | (ten-minute mark) => doing:  | prompt '' (HUD '[@interact] Rein in at the dragon's bones') | panel '' | journal 4->5; markers +["The hedge-bank warren"] -[] | slow 184 ms
PASS BS11 dragon_skeleton at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the dragon's bones' -> '[@interact] Dismount at the dragon's bones', 0.0 m/s]
PASS BS9 dragon_skeleton from the saddle he reads where he is  ['[@interact] Dismount at the dragon's bones']
    HITCH 1020 ms at d1 15:33 ()
    TOAST [d1 15:33] Journey saved.
region settlement hamlet_1 "Fenarbrook" at (540, 100): cloth, street round fold, 13 buildings, hearthfolk, chalk_downs
region settlement hamlet_2 "Uliamund" at (0, 620): fish, ring round well_square, 24 buildings, hearthfolk, steppe
region settlement hamlet_3 "Evorias" at (-580, 300): grain, green round green, 11 buildings, hearthfolk, blossom_vale
```

test_place_bodies_lane_cr:
```
FAIL PB13 bone_pit: twenty seeds are twenty places  [4 of 190 pairs are one plan; most alike 0.91, on average 0.33; house alike 0.00, yard alike 0.31, 7 heights]
```

test_place_bodies_stand:
```
FAIL BS3 fossil_bed respects done at the thing, and seen  [8.2 m short, '[@interact] Look over the fossil bed' (his words: 'Pay your respects') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. / after dark: Tusks and ribs thaw out of the ground every summer. Ivory hunters come
FAIL BS3 fossil_bed rob done at the thing, and seen  [10.2 m short, '[@interact] Look over the fossil bed' (his words: 'Dig for grave goods') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 37, "dropped": 35, "make_ms_max": 3274.267, "set_ms_max": 134.618, "faces": 46350 }]
```

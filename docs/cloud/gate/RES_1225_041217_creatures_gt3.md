# Result 1225_041217_creatures_gt3 (final, 04:45 UTC, by GT3)
- branch: claude/prod-creatures-bodies @ f36351e50; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_place_bodies (lane=cr): 83 of 84; it compiles again and dragon_skeleton is whole.** Left is the row known from 6bb04a5d: PB13 bone_pit, "twenty seeds are twenty places": 4 of 190 pairs are one plan (most alike 0.91, on average 0.33).

test_beast_places, test_beast_lairs and test_place_bodies_walk (lane=cr): green.

**test_place_bodies_stand, seven kinds, country on: 52 of 54, the two reds GT6 has on 6bb04a5d, to the metre.** fossil_bed: he stops 8.2 m short of "Pay your respects" and 10.2 m short of "Dig for grave goods"; "Read the stones" he reaches. It hangs on the place: asked for fossil_bed alone the test puts it on flat land at (350, 21) and it is 12 of 12 (row probe_fossil_alone); in the full list it lies in the High Snows at (-934, -848). e594adaf0 has a mend and runs in 1225_044249.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: probe_fossil.run2, test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_fossil.run2 | PASS | 199 | 4.3 | 1 |
| test_beast_lairs | PASS | 45 | 3.0 | 2 |
| test_beast_places | PASS | 66 | 2.8 | 2 |
| test_place_bodies_lane_cr | **red** | 119 | 2.9 | 2 |
| test_place_bodies_stand | **red** | 802 | 4.8 | 2 |
| test_place_bodies_walk_lane_cr | PASS | 62 | 2.7 | 2 |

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

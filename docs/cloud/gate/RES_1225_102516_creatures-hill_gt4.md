# Result 1225_102516_creatures-hill_gt4 (final)
- branch: claude/prod-creatures-hill; run on 0ce26e18; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

GT4 has the whole request: both runs of test_place_bodies and the fossil bed as well.

**test_beast_places, 84 of 85: BP12, for two of its 24 hills (seeds 5 and 21) earth stands before the bones.** The row walks from the dig toward the side of the shrine hook in steps of 0.9 m and allows ground up to 0.7 m above the land there, 2.1 m before the face; on those two it is higher. The back lies in the rising ground for all eight slopes and no hill is open at the top. 5 and 21 are both of plan 1 (seed mod 4). By reading, it fits 981892ddb ("the land by the fossil hill is high on one hand and low on the other, by the seed"): on these two the high hand is the dig's; not traced.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_beast_places | - | RED (exit 1) | 78 | 2.7 | 0 | - | 0ce26e18 |
| test_place_bodies_stand fossil_bed | - | PASS | 250 | 4.3 | 0 | 1414 | 0ce26e18 |
| test_place_bodies_walk | --fixed-fps 60 lane=cr | PASS | 80 | 2.7 | 0 | - | 0ce26e18 |
| test_place_bodies lane=cr from=901 | lane=cr from=901 | RED (exit -15) | 104 | 2.8 | 0 | - | 0ce26e18 |

test_beast_places, the failing lines:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- [] [] ["5: earth before the bones", "21: earth before the bones"]; 8 of 8
```

test_place_bodies lane=cr from=901, the failing lines:
```
PASS PB5 wolf_den: its card is done at things
PASS PB6 wolf_den: what is done there is seen
PASS PB7 wolf_den: its people and beasts have their place
PASS PB8 wolf_den: on falling ground nothing hangs, and he still walks up  [0 columns hang; ]
PASS PB11 wolf_den: it tells what ground it holds (keep_rects, keep_clear)
PASS PB9 wolf_den: lies off the road, its spot where he comes to  [0.00 m off, clear true]
PASS PB1 mammoth_graveyard: its row
PASS PB2 mammoth_graveyard: grows within its bounds  [22304 near, 9452 far, 695 ms]
PASS PB3 mammoth_graveyard: its seed makes it  [worker the same: true, 3 of 3 differ]
PASS PB13 mammoth_graveyard: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.77, on average 0.31; house alike 0.00, yard alike 0.31, 2 heights]
PASS PB4 mammoth_graveyard: he can walk up to it and stand at its things
PASS PB5 mammoth_graveyard: its card is done at things
```

# Result 1225_102516_creatures-hill_gt4 (final)
- branch: claude/prod-creatures-hill; run on 0ce26e18; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

GT4 has the whole request: both runs of test_place_bodies and the fossil bed as well.

**test_beast_places, 84 of 85: BP12, for two of its 24 hills (seeds 5 and 21) earth stands before the bones.** The row walks from the dig toward the side of the shrine hook in steps of 0.9 m and allows ground up to 0.7 m above the land there, 2.1 m before the face; on those two it is higher. The back lies in the rising ground for all eight slopes and no hill is open at the top. 5 and 21 are both of plan 1 (seed mod 4). By reading, it fits 981892ddb ("the land by the fossil hill is high on one hand and low on the other, by the seed"): on these two the high hand is the dig's; not traced.

The runs of test_place_bodies are left out here: 5d354ecde replaces this commit and GT3 has it (1225_104847), with BP12 green there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_beast_places | - | RED (exit 1) | 78 | 2.7 | 0 | - | 0ce26e18 |
| test_place_bodies_stand fossil_bed | - | PASS | 250 | 4.3 | 0 | 1414 | 0ce26e18 |
| test_place_bodies_walk | --fixed-fps 60 lane=cr | PASS | 80 | 2.7 | 0 | - | 0ce26e18 |

test_beast_places, the failing lines:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- [] [] ["5: earth before the bones", "21: earth before the bones"]; 8 of 8
```

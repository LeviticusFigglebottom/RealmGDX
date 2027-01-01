# Result 0101_033235_rooms-walls5-p4_gt5 (partial, 04:04 UTC, by GT5; 4 of 5)
- taken by GT5, 2027-01-01 03:34 UTC
- branch: claude/prod-rooms-inside-p4 @ 0110c22a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_life_house_inside | PASS | 313 | 5.1 | 0 | 2 |
| test_town_home_journey | PASS | 313 | 5.1 | 0 | 1 |
| test_sk_teachers_live | PASS | 518 | 5.3 | 0 | 0 |
| test_life_home_country | **red** (exit 1) | 1095 | 6.3 | 0 | 1 |

Still to come: test_life_inheritance

### test_life_home_country: failing lines
```
FAIL HC11 s216172782113783841:settlement_hamlet_3_b53: at 1836 places round it he is not in it, at 1836 within he is  [told in [(-1.5, -0.0625, 0.25), (-1.5, -0.0625, 0.5), (-1.5, -0.0625, 0.75), (-1.5, -0.0625, 1.0), (-1.5, -0.0625, 1.25), (-1.5, -0.0625, 1.5)], offered { "room": (-1.25, -0.0625, 0.25), "hearth": (-1.25, -0.0625, 0.75), "out": (-0.75, -0.0625, 0.75), "piece": (0.25, -0.0625, 1.5), "chest": (0.25, -0.0625, 3.25), "bed": (1.25, -0.0625, 3.0) }, lost within [(-0.5, -0.0625, 3.5), (-0.5, -0.0625, 3.75), (-0.5, -0.0625, 4.0), (-0.5, -0.0625, 4.25), (-0.5, -0.0625, 4.5), (-0.5, -0.0625, 4.75)]]
LIFE HOME COUNTRY: 1 FAILED
```

# Result 1224_200521_weapons-slopesW2_gt4 (final)
- branch: claude/prod-slopes-water2; run on 34bdca2a, 3894df29, 59508262, 8945d9a0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 6 pass, 2 not green; SCRIPT ERROR 0

**test_water: not this branch.** 21 points of the millrace are dry, from (-88.2, 18.4) to the west. The same row is red on claude/pc-country-ground 8945d9a0, and green on W1 3894df29 and on the country before the new ground (prod-motion-ride 59508262, one commit on 147930b4b that touches no water). So it came with look-ground 3144d7e6 and prod-worldgen-country (between 147930b4b and 8945d9a0); not bisected further.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_dry_after_water | - | PASS | 135 | 3.2 | 0 | 122 | 34bdca2a |
| test_landmarks_dry | - | PASS | 83 | 2.8 | 0 | - | 34bdca2a |
| test_water | - | RED (exit 1) | 77 | 2.7 | 0 | - | 34bdca2a |
| test_home_roads_ridden | - | PASS | 83 | 2.8 | 0 | - | 34bdca2a |
| water_on_W1_3894df29 | - | PASS | 80 | 2.7 | 0 | - | 3894df29 |
| water_on_8945d9a0 | - | RED (exit 1) | 100 | 3.1 | 0 | - | 8945d9a0 |
| water_on_147930b4b_plus_motion | - | PASS | 101 | 3.1 | 0 | - | 59508262 |
| test_out_of_the_water | - | PASS | 1524 | 3.0 | 0 | 122 | 34bdca2a |

test_water, the failing lines:
```
FAIL the millrace is wet from the river to the pond and runs that way (21 dry [(-88.2, 18.4), (-88.6, 18.5), (-89.0, 18.5), (-89.3, 18.6), (-89.6, 18.7), (-89.9, 18.8)], 0 against)
```

water_on_8945d9a0, the failing lines:
```
FAIL the millrace is wet from the river to the pond and runs that way (21 dry [(-88.2, 18.4), (-88.6, 18.5), (-89.0, 18.5), (-89.3, 18.6), (-89.6, 18.7), (-89.9, 18.8)], 0 against)
```

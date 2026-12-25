# Result 1225_182618_creatures-hill-a_gt3 (final, 18:41 UTC, by GT3)
- branch: claude/prod-creatures-yards @ fbdee0fb9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

One red: `PB13 fossil_bed: twenty seeds are twenty places [3 of 190 pairs are one plan; most alike 0.93 ...]`, only from=1301; the default run and 901 are green, 1701 and 2101 too (1225_182624_creatures-hill-b_gt3).

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | PASS | 66 | 3.1 | 0 |
| test_place_bodies_kinds_fossil_bed_lane_cr | PASS | 54 | 3.1 | 1 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301 | **red** | 47 | 3.1 | 2 |
| test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_901 | PASS | 48 | 3.1 | 2 |

test_place_bodies_kinds_fossil_bed_lane_cr_layouts_1_from_1301:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.93, on average 0.53; house alike 0.60, yard alike 0.26, 6 heights]
```

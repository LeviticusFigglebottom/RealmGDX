# Result 1223_100209_creatures (part, 2 to come, 10:28 UTC, by GT3)
- branch: claude/prod-lord-probe @ 09573912b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_dungeon_roost: RO2, seed 1, the fight room L2R03 is a little short of floor (205, wanted 208); it was 207 in this lane's 1223_054502.** Everything else in it passes. The run on the lane's own parent 9066083b follows (343418ac, the integration parent, does not have the test).

2 pass, 2 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creatures | **red** | 186 | 0.4 | 3 |
| test_dungeon_roost | **red** | 36 | 1.0 | 3 |
| test_lord_bodies | PASS | 6 | 0.5 | 3 |
| test_roost_beast | PASS | 97 | 2.6 | 3 |

test_creatures:
```
  [FAIL] MIRROR :: war_dog: left and right are one shape reflected - 34 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.1584 voxels
  [FAIL] BAKED :: every creature is baked from its present data - 161 baked, stale ["jaguar", "tapir", "tapir_young", "war_dog"] (run tools/creatures/bake_creatures.gd)
```

test_dungeon_roost:
```
  [FAIL] [RO2] seed 1: clear 25.6 m across, built in 3457 ms, walk [] space ["FIGHT_ROOM_TIGHT:L2R03:205<208"]
SUMMARY: 17/18 PASS, 1 FAIL
```

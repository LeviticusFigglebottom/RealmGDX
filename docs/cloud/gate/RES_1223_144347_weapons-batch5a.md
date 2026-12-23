# Result 1223_144347_weapons-batch5a (part, 15:03 UTC)
- branch: claude/pc-one-batch5 @ 6db56d50; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_door_in_a_fight | - | PASS | 217 | 3.7 | 0 | 122 | 6db56d50 |
| test_bout_and_guard | - | PASS | 247 | 4.2 | 0 | 122 | 6db56d50 |
| test_valley_mounts | - | RED (exit 1) | 326 | 3.7 | 0 | 244 | 6db56d50 |

test_valley_mounts, the failing lines:
```
  [FAIL] STABLE :: at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge) — 48.7 m out, road 9.3 m
SUMMARY 111/112
```

To come: test_valley_saddle, test_war_march, test_siege_town, test_small_crown

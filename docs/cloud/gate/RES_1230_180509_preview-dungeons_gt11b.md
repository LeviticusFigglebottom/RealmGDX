# Result 1230_180509_preview-dungeons_gt11b (whole, 18:42 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29-z @ 6655e0bec7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **9 pass, 3 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 18:06 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_site_made | 6655e0bec7 | pass | 43 | 3.2 | 0 | 0 | 2 |
| test_slain_stay_down | 6655e0bec7 | pass | 37 | 3.2 | 0 | 0 | 2 |
| test_every_script_loads | 6655e0bec7 | pass | 126 | 3.3 | 0 | 0 | 2 |
| test_last_procession | 6655e0bec7 | pass | 52 | 3.8 | 0 | 0 | 2 |
| test_site_late_ways | 6655e0bec7 | pass | 161 | 5.0 | 0 | 0 | 2 |
| test_db_mouths | 6655e0bec7 | pass | 278 | 3.4 | 0 | 0 | 2 |
| test_site_composer | 6655e0bec7 | RED | 223 | 3.8 | 0 | 0 | 2 |
| test_db_lord_ship | 6655e0bec7 | pass | 102 | 4.1 | 0 | 0 | 2 |
| test_dungeon_watch | 6655e0bec7 | pass | 475 | 4.5 | 0 | 0 | 2 |
| test_valley_site_dungeon_mount | 6655e0bec7 | RED | 265 | 6.4 | 0 | 3 | 1 |
| test_valley_site_dungeon_mount (run 2, alone) | 6655e0bec7 | RED | 234 | 6.4 | 0 | 3 | 0 |
| test_valley_site_dungeon_mount~on_batch11_e961322b | e961322be0 | pass | 289 | 6.1 | 0 | 3 | 1 |
| zz_probe_dungeon_mount | 6655e0bec7 | RED | 222 | 6.4 | 0 | 3 | 1 |

### test_site_composer, run 1: RED (exit 1)
```
[FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:93<96"]
[FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:93<96"]
SUMMARY: 52/54 PASS, 2 FAIL
--- last lines
  [PASS] [CO2:made_undermining_2] view
  [PASS] [CO2:made_undermining_2] play
  [PASS] [CO4:made_undermining_2] planted: the key of lock0 lies in the lord's own hall, and it is caught
SUMMARY: 52/54 PASS, 2 FAIL
```

### test_valley_site_dungeon_mount, run 1: RED (exit 1)
```
[FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
--- last lines
  [PASS] SM9 no site levels with the region off; the barrow stands
SUMMARY: 24/25 PASS, 1 FAIL
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_valley_site_dungeon_mount, run 2: RED (exit 1)
```
[FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
--- last lines
  [PASS] SM9 no site levels with the region off; the barrow stands
SUMMARY: 24/25 PASS, 1 FAIL
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### zz_probe_dungeon_mount, run 1: RED (exit 1)
```
[FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
--- last lines
  [PASS] SM9 no site levels with the region off; the barrow stands
SUMMARY: 24/25 PASS, 1 FAIL
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### zz_probe_dungeon_mount, run 1: the lines asked for (3)
```
PROBE walk not ok: site site_11 kind smugglers_cove preset made_pumps_1 seed 95128562 level 0 | { &"ok": false, &"violations": ["STAIR_VOXEL_WIDTH:K00:up:13"], &"reached_cells": 301243, &"reached_rooms": { "L0R00": 22819, "L0R01": 56839, "L0R02": 13315, "L0R03": 7919, "L0R04": 9180, "L0R05": 28421, "L0R06": 113930 }, &"min_headroom": 32, &"stands": 304540, &"roi_columns": 413187, &"ms": { &"grid": 2775.102, &"grid_phases": [133.953, 1222.045, 1329.865], &"flood": 283.552, &"checks": 113.435, &"total": 3172.089 } }
     slot 11 entrance_site_11: site site_11 level 0 of 2, 660 chunks, reach 301243, walk_ok false, 3 occupants, 40 lights
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
```

**test_valley_site_dungeon_mount, SM1: red twice, also alone; green on batch 11 alone (e961322b). It comes from the dungeons branch, and the cause is one stair.**
- Slot 11, site_11, is there a new place laid out by hand: preset **made_pumps_1**, kind smugglers_cove, seed 95128562, level 0. SiteDungeonWalk.lint says `STAIR_VOXEL_WIDTH:K00:up:13`: the stair K00, upward, is 13 voxels wide where the rule wants more. (On batch 11 the same slot holds another, three-level place.)
- **Nobody is shut in or out:** all seven rooms of the level are reached (L0R00 to L0R06, 301243 cells). It is a narrow stair, no dead end.
- Read off a scratch copy that prints what the walk says (row zz_probe_dungeon_mount; nothing else changed in it).

test_site_composer, two rows (CO2, space): in made_bearers_fire_1 and _2 the fight room L1R03 has 93 of the 96 it should have. It is a matter of the laid room, not of time or load; the row has been red on this branch before with other rooms (1230_120322: made_undermining_2, L0R07 62 of 64). Not repeated.

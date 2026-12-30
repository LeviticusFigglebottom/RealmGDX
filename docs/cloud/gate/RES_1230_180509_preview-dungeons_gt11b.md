# Result 1230_180509_preview-dungeons_gt11b (whole, 18:37 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29-z @ 6655e0bec7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **9 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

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

**test_valley_site_dungeon_mount, SM1, is a fault of a place and not of the test: slot 11, site_11, level 0, answers walk_ok false (the eleven others true): 660 chunks, reach 301243.** On 1b989dd7..e21c6f22 of the dungeons branch it was still true. It runs once more, and on batch 11 alone (e961322b), to tell whose it is.

test_site_composer, two rows (CO2, space): in made_bearers_fire_1 and _2 the fight room L1R03 has 93 of the 96 it should have. It is a matter of the laid room, not of time or load; the row has been red on this branch before with other rooms (1230_120322: made_undermining_2, L0R07 62 of 64). Not repeated.

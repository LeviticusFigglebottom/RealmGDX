# Result 1230_200922_dungeons-mount_gt12 (complete, by GT12, 20:55 UTC)
- branch: claude/prod-dungeons-r29-z @ c0846200dd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 3 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**c0846200dd: every line that begins with slot, and every line with SM1, FAIL, lint or fault, whole:**
```
  [PASS] SM1 the valley is up with the region on
     slot 1 entrance_site_1: site site_1 level 0 of 1, 1178 chunks, reach 210867, walk_ok true, 11 occupants, 82 lights
     slot 2 entrance_site_2: site site_2 level 0 of 2, 529 chunks, reach 138313, walk_ok true, 3 occupants, 45 lights
     slot 3 entrance_site_3: site site_3 level 0 of 1, 851 chunks, reach 209768, walk_ok true, 7 occupants, 62 lights
     slot 4 entrance_site_4: site site_4 level 0 of 1, 874 chunks, reach 257401, walk_ok true, 11 occupants, 96 lights
     slot 5 entrance_site_5: site site_5 level 0 of 3, 1178 chunks, reach 238751, walk_ok true, 14 occupants, 92 lights
     slot 6 entrance_site_6: site site_6 level 0 of 3, 368 chunks, reach 161841, walk_ok true, 3 occupants, 58 lights
     slot 7 entrance_site_7: site site_7 level 0 of 2, 594 chunks, reach 199288, walk_ok true, 4 occupants, 88 lights
     slot 8 entrance_site_8: site site_8 level 0 of 2, 529 chunks, reach 147974, walk_ok true, 9 occupants, 33 lights
     slot 9 entrance_site_9: site site_9 level 0 of 3, 368 chunks, reach 125348, walk_ok true, 8 occupants, 37 lights
     slot 10 entrance_site_10: site site_10 level 0 of 2, 644 chunks, reach 188737, walk_ok true, 5 occupants, 72 lights
     slot 11 entrance_site_11: site site_11 level 0 of 3, 561 chunks, reach 155198, walk_ok false, 4 occupants, 50 lights
     slot 12 entrance_site_12: site site_12 level 0 of 6, 496 chunks, reach 144139, walk_ok true, 3 occupants, 30 lights
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
     slot state on entry: { "keys_taken": [], "secrets_found": [], "rewards_taken": [], "packs_slain": [], "levels_visited": [0], "stage": "", "delve_marks": ["supply:L00"] }
  [PASS] SM10 slot 11 fields 4 of its 4 occupants as the player's foes, with loot wired
  [PASS] SM10 putting down all 2 of pack 0/L0R00/hearth_drake (hearth_drake) is a slay over the bus, and the pack is not fielded again
  [PASS] SM12 in a fight the level offers only doors, gates and ways (3 places, 3 offer something in peace), and the stair
  [PASS] SM12 a stair taken before its level is built waits for it and arrives (level 0 -> 1, worst step 57.0 ms)
  [PASS] SM11 slot 11's pool in made-up basin holds water at its centre (y 1.362, want 1.363); a stride past its rim reads dry
  [PASS] SM14 the level behind the stair was built ahead of him; going down took 47 ms on the main thread (waited 11703 ms for it; level 1 by K01, ready true, { &"ok": true, &"level": 1, &"at": (8201.844, 2.26875, 1049.906) })
  [PASS] SM15 left on level 1, the mouth leads to level 0 (planted, not told: 1)
  [PASS] SM15 a level that waits is the one of the plan the place has now (same plan: kept true)
  [PASS] SM13 a player saved where the level has rock now stands at its entrance; on a floor he stays (kept true, moved true)
SUMMARY: 24/25 PASS, 1 FAIL
```

**bbe864cbe7: every line that begins with slot, and every line with SM1, FAIL, lint or fault, whole:**
```
  [PASS] SM1 the valley is up with the region on
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_valley_site_dungeon_mount.PROBE | c0846200 | **FAIL** rc=1 | 315 | 6.6 | 0 | 1 |
| test_valley_site_dungeon_mount | c0846200 | **FAIL** rc=1 | 355 | 6.5 | 0 | 1 |
| test_valley_site_dungeon_mount.on_bbe864cb | bbe864cb | **killed (memory?)** rc=-9 | 185 | 5.9 | 0 | 1 |

**test_valley_site_dungeon_mount.PROBE** @ c0846200 (rc=1, 315 s)
```
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
```

**test_valley_site_dungeon_mount** @ c0846200 (rc=1, 355 s)
```
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
SUMMARY: 24/25 PASS, 1 FAIL
```

**test_valley_site_dungeon_mount.on_bbe864cb** @ bbe864cb (rc=-9, 185 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

--- region on, seed 1
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
  [PASS] SM1 the valley is up with the region on
```

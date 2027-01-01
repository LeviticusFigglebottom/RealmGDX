# Result 0101_130145_dungeons-truth_gt3 (FINAL, 16:29 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 4de843922; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL, 16:30 UTC.** RED on 4de8439222: db_judge J5 and db_judge_live W5 (both green on c7185ae589), site_presets P6a (known) and P6d, lord_rooms LM7. All else green, the loads too.

**GT3 has the whole of this list, on 4de8439222**; test_mouth_walks stands on RES_0101_095459 (a3896c308b) and is not run again, as the request allows.

**test_db_judge J5 RED, but not for a false line:** of 840 plans NONE tells of what does not stand there (the list of lies is empty). The row also wants more than a third of the plans (280) to name a piece of their room, and 192 do.
**test_db_judge_live W5 RED:** all three of its lines are empty: in that den nothing is said at all. 322cd42e94 and 46bb3ddb15 already ask the row in another place;
test_site_deal and test_db_bosses_unit of this list run on the newer 3f15a77efc, and so does the table of places (RES_0101_132555_dungeons-moments4_gt3.md).

**test_site_presets:** RED in two rows, P6a and P6d, 92 of 94.
```
  [FAIL] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- ["world 1: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 2: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 3: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 4: made_bearers_fire_1 stands where it does not fit (barrow, tier 1)"]
  [FAIL] [P6d] twelve worlds dealt by the way from home: the tiers drawn, no strong place in the nearer half, no two together -- 4 strong; ["world 2: other tiers than were drawn", "world 4: other tiers than were drawn", "world 6: other tiers than were drawn", "world 9: other tiers than were drawn"]
SUMMARY: 92/94 PASS, 2 FAIL, 326.7 s
```
P6a is red on 5c687ddab0 too (RES_0101_131224). P6d (other tiers than were drawn, in four of twelve worlds) is a row that base does not have yet, so there is nothing to compare it with. test_db_lord_sees and test_db_lord_sheets (--fights=8) GREEN.

**test_lord_rooms RED in LM7 alone, 1292 of 1293:** two new lords have no row of their own (the measure of the body a hall is built for). test_lord_roofs, composer, way_out, site_made, howe_rumour GREEN.
```
  [FAIL] LM7 :: 22 bodies measured, 22 asked; without a row: ["boss_blight_source", "boss_last_procession"]; without a hall: []
```

8 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_judge | **red** | 162 | 3.5 | 1 |
| test_db_judge_live | **red** | 51 | 3.8 | 1 |
| test_db_lord_sees__fights_8 | PASS | 401 | 4.2 | 1 |
| test_db_lord_sheets__fights_8 | PASS | 343 | 4.3 | 1 |
| test_every_script_loads | PASS | 165 | 3.5 | 1 |
| test_howe_rumour | PASS | 50 | 3.5 | 2 |
| test_lord_roofs | PASS | 481 | 5.8 | 1 |
| test_lord_rooms | **red** | 599 | 5.7 | 1 |
| test_site_composer | PASS | 284 | 4.0 | 1 |
| test_site_made | PASS | 70 | 3.5 | 2 |
| test_site_presets | **red** | 378 | 4.6 | 1 |
| test_site_way_out | PASS | 223 | 3.8 | 2 |

test_db_judge:
```
  [FAIL] [J5] of 840 plans none tells of what does not stand there; 192 name a piece of their room -- []
```

test_db_judge_live:
```
  [FAIL] [W5] what stands in the moment's room is told once, there only, and nothing that does not happen -- ||
```

test_lord_rooms:
```
  [FAIL] LM7 :: 22 bodies measured, 22 asked; without a row: ["boss_blight_source", "boss_last_procession"]; without a hall: []
```

test_site_presets:
```
  [FAIL] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- ["world 1: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 2: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 3: made_bearers_fire_1 stands where it does not fit (barrow, tier 3)", "world 4: made_bearers_fire_
  [FAIL] [P6d] twelve worlds dealt by the way from home: the tiers drawn, no strong place in the nearer half, no two together -- 4 strong; ["world 2: other tiers than were drawn", "world 4: other tiers than were drawn", "world 6: other tiers than were drawn", "world 9: other tiers than were drawn"]
SUMMARY: 92/94 PASS, 2 FAIL, 326.7 s
```

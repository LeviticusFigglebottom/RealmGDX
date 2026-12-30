# RES 1230_001214_dungeons_r29_gt7
- **FINAL**, GT7, 2026-12-30 12:06 UTC. claude/prod-dungeons-r29 6347eecd2. **Taken by GT7, 05:44 UTC: test_last_procession, test_last_procession_live, test_site_level_ahead, test_site_presets, test_site_puzzles, test_db_loot_rules, test_db_loot_roller, test_db_bosses_e2e, test_valley_site_dungeon_mount.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 6 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 3 suites.

- Run on the branch's next requested commit, **1b989dd74** (1230_002523), which holds 6347eecd2. The head, 8b68ad182, is work in progress and not asked for.
- `test_site_puzzles` S3: the family `bearers_fires` appears in no place of the regions looked at ("every family appears"); every other row is green.
- `test_db_bosses_e2e` BE5 (the hoard's own line is not told): the known fault of the ui join; **GT9 has cause and proof in RES_1229_222413_lead-core_gt9**, and on e21c6f222a, this lane's newer commit, GT11b has the suite green. **One thing more for the cure: a longer list alone does not help.** With `TOAST_WAITING := 40` in place of 4 and nothing else changed, BE5 here and BE2 and BE4 of `test_db_barrow_e2e` are red as before (`:forty_lines`): the fight's own lines stand before the find and are read out first, one at a time.
- `test_valley_site_dungeon_mount` SM8 (loose bodies of the country counted while its workers still make them, and a SCRIPT ERROR of the test at line 573 on one already gone): turns from run to run; GT11b had it red, then green on e21c6f222, the newer commit. 
- `test_valley_site_dungeon_mount`, repeated: the first count is green now, the second one (the planted orphans) red, for bodies the country's workers are just making. The test's; mended on claude/cloud-z-r29 by be8267c92 ("the second count waits as long as the first"), which this branch lacks. No loose body of a dungeon in either run that stayed.

## Red
- `test_site_puzzles` rc 1, 227 s, 0 SCRIPT ERROR, peak 3305 MB, 1 beside at start
    - [FAIL] [S3] every family appears -- missing ["bearers_fires"]
- `test_db_bosses_e2e` rc 1, 243 s, 0 SCRIPT ERROR, peak 5060 MB, 1 beside at start
    - [FAIL] BE5 what he kept is told on the screen: "Physician Maud Harrow the Black Physician falls. You take: blight ichor."
    - SUMMARY: 11/12 PASS, 1 FAIL
- `test_valley_site_dungeon_mount` rc 1, 375 s, 1 SCRIPT ERROR, peak 6311 MB, 1 beside at start
    - [FAIL] SM8 unmounting every level leaves no site node and no orphan SiteCollision_settlement_hamlet_2_g0_-2 (StaticBody3D), Site_settlement_hamlet_2_g1_-2 (Node3D), Site_settlement_hamlet_2_g0_-2 (Node3D), SiteCollision_entrance_site_11 (StaticBody3D), SiteCollision_settlement_hamlet_2_g1_-1 (StaticBody3D),  (Control chronicle_viewer_screen.gd), Site_entrance_site_11 (Node3D), Site_settlement_hamlet_2_g1_-1 (Node3D),
    - SCRIPT ERROR: Cannot call method 'get_script' on a null value.
    - [FAIL] SM8 two planted orphans are both counted ()
    - SUMMARY: 23/25 PASS, 2 FAIL
- `test_db_bosses_e2e:forty_lines` rc 1, 207 s, 0 SCRIPT ERROR, peak 5117 MB, 1 beside at start
    - [FAIL] BE5 what he kept is told on the screen: "Physician Maud Harrow the Black Physician falls. You take: blight ichor."
    - SUMMARY: 11/12 PASS, 1 FAIL
- `test_db_barrow_e2e:forty_lines` rc 1, 171 s, 0 SCRIPT ERROR, peak 4770 MB, 1 beside at start
    - [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
    - [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
    - [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
    - SUMMARY: 8/11 PASS, 3 FAIL
- `test_valley_site_dungeon_mount:again` rc 1, 378 s, 0 SCRIPT ERROR, peak 6333 MB, 1 beside at start
    - [FAIL] SM8 two planted orphans are both counted (SiteCollision_settlement_hamlet_2_c (StaticBody3D), Flora_9_0 (StaticBody3D), DungeonSlot_1 (Node3D), Stall (Node3D settlement_stall.gd),  (Node3D voxel_overworld.gd), Site_settlement_hamlet_2_g0_-1 (Node3D), Site_settlement_hamlet_2_c (Node3D), Block_1_0_3_1 (Node3D))
    - SUMMARY: 24/25 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_last_procession | 1b989dd74 | pass | 58 | 3.7 | 0 |
| test_site_level_ahead | 1b989dd74 | pass | 253 | 5.5 | 0 |
| test_last_procession_live | 1b989dd74 | pass | 340 | 5.2 | yes |
| test_site_presets | 1b989dd74 | pass | 295 | 4.4 | 0 |
| test_db_loot_rules | 1b989dd74 | pass | 38 | 3.3 | 0 |
| test_db_loot_roller | 1b989dd74 | pass | 38 | 3.2 | 0 |

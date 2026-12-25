# RES 1224_233500_switch-first-a_gt7
- **FINAL**, GT7, 2026-12-25 19:36 UTC. claude/cloud-t-switch d7bfed25c, REALM_REGION unset (the open country ON). **Taken by GT7, 00:05 UTC the last of them: test_esc_hamlet_inn, test_we_horse_e2e, test_inn_hour, test_town_work_time, test_town_fair_day, test_wild_encounter_save, test_world_furnished_inn, test_orientation_save_and_multislot, test_flagon_night_counts, test_ws9_census_inn, test_inn_town, test_four_slot_lockstep_soak, test_db_site_after, test_db_barrow_traps, test_site_kept, test_valley_site_draw, test_valley_spell_barrow, test_valley_mounts, test_we_horse_keys.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **14 green, 5 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 14 suites.

- **`test_we_horse_e2e`: the switch's.** Country on: AWAY, BUY, BAGS, SAVE red (4); the same sha with REALM_REGION=0: green. In another town horses of home stand at a rail ([3, 1]), beside her the prompt is "Harrow's Stable" and not her name, and after the load he is not in the saddle.
- `test_esc_hamlet_inn` is green but reaches 8.1 GB with the country on.
- Seen beside this list, on the same file: `region_pager.gd:1622` throws on a freed node (RES_1224_224222_cloud-y-bodies-final_gt7).
- `test_ws9_census_inn`: red with REALM_REGION=0 too, the same numbers (176 of 170, 17 materials of 15): the tree's, not the switch's.
- **`test_valley_mounts` RIDE: the switch's.** At a sprint she stands against a wall (refusal wall 108 times), three rows red; with REALM_REGION=0 she gallops at 9.6 m/s. T has mended the test's heading (SWITCH.md). PERF is over 100 us on both sides on this full box (137 on, 172 off): no verdict on the clock.
- `test_site_kept`: cut at 1800 s with the country on and off, the nine rows it reached (KE1 to KE6, 270 levels) all PASS, KE7 and the second playtest not reached: it needs a longer clock on this box, it is no red.
- `test_we_horse_keys`: HOLLOW is red without the country too; only RIDE (she does not get out from the rail, 8.4 m) is the switch's.

## Red
- `test_we_horse_e2e` rc 4, 241 s, 0 SCRIPT ERROR, peak 4163 MB, 1 beside at start
    - [FAIL] AWAY :: in another town nobody of home has a horse at a rail -- [3, 1], then [3, 1]
    - [FAIL] BUY :: beside her the words name her -- [@interact] Harrow's Stable
    - [FAIL] BAGS :: at the shoulder the key mounts, as ever
    - [FAIL] SAVE :: he is in the saddle of the horse he took -- {  }
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): green 169 s
- `test_ws9_census_inn` rc 1, 64 s, 0 SCRIPT ERROR, peak 4224 MB, 1 beside at start
    - [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
    - [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
    - [FAIL][materials] materials = 17 (budget 15)
    - [FAIL][materials] materials = 17 (budget 15)
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): RED too (rc 1): [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170) // [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170) // [FAIL][materials] materials = 17 (budget 15) // [FAIL][materials] materials = 17 (budget 15) 68 s
- `test_valley_mounts` rc 4, 292 s, 0 SCRIPT ERROR, peak 4131 MB, 2 beside at start
    - [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"wall": 108 }
    - [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.01, fov +0.0
    - [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 137.4 us, idle 6.8 us, live average 261.9 us
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): RED too (rc 1): [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 171.8 us, idle 9.9 us, live average 187.4 us 203 s
- `test_we_horse_keys` rc 3, 507 s, 0 SCRIPT ERROR, peak 4126 MB, 2 beside at start
    - [FAIL] RIDE :: the move keys take her out from the rail -- 8.4 m from home
    - [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
    - [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): RED too (rc 2): [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it) // [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1 386 s
- `test_site_kept` rc 124 (guard: cut for time), 1802 s, 0 SCRIPT ERROR, peak 3155 MB, 1 beside at start
    - no FAIL line; last lines:
    -   [PASS] KE6 rev 1: 270 levels, 0 with a fault: 
    -   [PASS] KE3 rev 1: the mine is that of that playtest: true (today's would be another: true); the barrow never entered is today's: true
    -   [PASS] KE3 it mounts; 5 of 5 rooms stand where they stood; the walk finds []
    -   [PASS] KE3 lock lock0 is open, the chest of L0R03 empty, of the pack of 2 that fell nobody stands again (5 stand, 5 due); open: ["lock:lock0"]
    -   [PASS] KE4 the save has the plan (3214 letters), and it is the one he gets
    -   [PASS] KE5 the catacomb entered today is the same under another planner: true
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): RED too (rc 124): no FAIL line 1801 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_inn_hour | d7bfed25c | pass | 68 | 4.3 | yes |
| test_esc_hamlet_inn | d7bfed25c | pass | 324 | 8.1 | yes |
| test_town_work_time | d7bfed25c | pass | 173 | 4.1 | yes |
| test_town_fair_day | d7bfed25c | pass | 279 | 4.2 | yes |
| test_world_furnished_inn | d7bfed25c | pass | 96 | 3.4 | yes |
| test_orientation_save_and_multislot | d7bfed25c | pass | 64 | 2.5 | yes |
| test_flagon_night_counts | d7bfed25c | pass | 314 | 4.3 | yes |
| test_wild_encounter_save | d7bfed25c | pass | 741 | 4.3 | yes |
| test_four_slot_lockstep_soak | d7bfed25c | pass | 58 | 2.5 | yes |
| test_db_site_after | d7bfed25c | pass | 62 | 2.5 | 0 |
| test_inn_town | d7bfed25c | pass | 183 | 4.9 | yes |
| test_valley_site_draw | d7bfed25c | pass | 111 | 5.8 | 0 |
| test_valley_spell_barrow | d7bfed25c | pass | 87 | 3.2 | 0 |
| test_db_barrow_traps | 4d04747b0 | pass | 213 | 3.1 | 0 |

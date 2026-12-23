# Result 1223_155637_one-playtest3_d (complete, by GT6)
- branch: claude/pc-playtest3 @ c6f5dee3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **34 pass, 16 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 37

**FINAL. Rows 344 to 381, all 38 run: 32 green, 6 red. No red is a load matter: each came again alone on the frozen tree 5ab9c11b with the same numbers.**

| row | suite | verdict |
|---|---|---|
| 363 | test_ws9_census_inn | **new** against 818bd4e4: drawing budget, 176 of 170 and 17 of 15 materials |
| 365 | test_ws9_census_hamlet | **new** against 818bd4e4: 10 of 9 materials |
| 364 | test_ws9_census_valley | on the trunk too, further over here |
| 357 | test_health_and_minute HM2 | old, the same on the trunk |
| 369 | test_w_fix_forge_live F2 | old, the same on the trunk; the test's own reading |
| 374 | test_inn_purse IP09 | old, the same on the trunk; a player can meet it |

Nothing here stands against the playtest. Rows 344 to 375, 377 to 380 ran on c6f5dee3; 376, 381 and all the repeats on 5ab9c11b.

**Core rows 344 (test_world_furnished_inn) to 381 (test_drop_words), taken by GT6 at the lead's word of 13:23 ET.** Counted as in GT7's and GT4's files: the list of b39e1a4d, 457 rows, the five lints first (306 test_wild_scenic_reach, 343 test_z_stations_purse). The row's number stands behind each suite. A red one runs once more alone, then on claude/one 818bd4e4.
From 18:52 UTC on everything runs on the frozen tree **5ab9c11b** (lead, 13:48 ET); each row says its commit.

## The red rows and their verdicts in full
**The three census rows (363, 364, 365) are one matter: this build draws a little more than the trunk in the inn, the valley and the hamlet, mostly new meshes with a material each. No fault a player meets; a cost.**
- **Row 357, test_health_and_minute, HM2: old, the trunk has it with the same numbers** ([900, 960, 960, 1141.0] on 818bd4e4 too). After F9 the sky is back at the saved 18:41 (HM1 green), but the Chronicle's own clock stands at 15:00, where the journey began, not at 18:00.
- **Row 363, test_ws9_census_inn: NEW in this build, green on 818bd4e4.** The inn is over its drawing budget: estimate_in_play 176, trunk 160 (170 allowed), materials 17, trunk 15 (15 allowed). In the census the inn has gained two meshes, each with a material of its own and a shadow (geometry 129 to 131).
- **Row 364, test_ws9_census_valley: red on the trunk too, but this build is further over**: start view 66 (trunk 51, 35 allowed), worst heading 81 (67, 48), geometry 72 (59, 49), mesh surfaces 73 (60, 50). Thirteen meshes more than on the trunk, each with a material of its own (materials 6 to 19), ten of them cast a shadow: one shared material, or one mesh, would take back most of it.
- **Row 365, test_ws9_census_hamlet: NEW in this build, green on 818bd4e4.** One material too many: 10, trunk 8 (9 allowed). What else moved in its census, trunk and here: estimate_in_play 207 to 217, estimate_in_play_worst 256 to 264, estimate_start_view 258 to 266, estimate_worst_heading 279 to 287, geometry 136 to 138, mesh_surfaces 141 to 143, shadow_casters 44 to 46, shadow_surfaces 44 to 46.
- **Row 369, test_w_fix_forge_live, F2 (WORTH): old, the trunk has it with the same numbers.** The test's own: it looks for "(N copper)" on the smith's sell button and finds nothing (`offer: -1` three times), and then wants the pay to equal that offer. The smith paid 178, 177 and 133 for pieces whose fair worth is 178, 177 and 179; whether 133 is what the third card said, this run cannot tell.
- **Row 374, test_inn_purse, IP09: old, red on 818bd4e4 too, in the same words. But it is one a player can meet: a theft in the Flagon has no consequence.** A day after stealing from Tobble Brask nobody in Belorgard holds the news (0 holders, no line, no warrant); the deed has "victim 0, witnesses []", so there is nobody to tell it. The purse itself is right on all readings (IP07).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_world_furnished_inn (row 344) | c6f5dee3 | pass | 50 | 3.0 | 0 |
| test_ws3_talk (row 345) | c6f5dee3 | pass | 36 | 2.2 | 0 |
| test_ws3_dialogue_s09 (row 346) | c6f5dee3 | pass | 2 | 0.0 | 0 |
| test_ws3_valley_talk_live (row 347) | c6f5dee3 | pass | 68 | 3.2 | 0 |
| test_ws3_hamlet_talk_live (row 348) | c6f5dee3 | pass | 136 | 3.5 | 0 |
| test_orientation_line (row 349) | c6f5dee3 | pass | 38 | 2.2 | 0 |
| test_orientation_save_and_multislot (row 350) | c6f5dee3 | pass | 46 | 2.2 | 0 |
| test_orientation_never_sticks (row 351) | c6f5dee3 | pass | 36 | 2.2 | 0 |
| test_flagon_night_counts (row 352) | c6f5dee3 | pass | 233 | 3.5 | 0 |
| test_orientation_card_moves_on (row 353) | c6f5dee3 | pass | 80 | 3.2 | 0 |
| test_leaving_asks (row 354) | c6f5dee3 | pass | 247 | 4.3 | 0 |
| test_onboarding_card_height (row 355) | c6f5dee3 | pass | 8 | 0.3 | 0 |
| test_martas_room (row 356) | c6f5dee3 | pass | 88 | 4.8 | 0 |
| test_health_and_minute (row 357) | c6f5dee3 | **FAIL** rc=1 | 267 | 3.5 | 0 |
| test_orientation_live (row 358) | c6f5dee3 | pass | 221 | 4.5 | 0 |
| test_talk_face_valley (row 359) | c6f5dee3 | pass | 76 | 3.3 | 0 |
| test_talk_face_hamlet (row 360) | c6f5dee3 | pass | 140 | 3.5 | 0 |
| test_ws9_prop_baker (row 361) | c6f5dee3 | pass | 2 | 0.0 | 0 |
| test_ws9_census_dungeon (row 362) | c6f5dee3 | pass | 42 | 4.4 | 0 |
| test_ws9_census_inn (row 363) | c6f5dee3 | **FAIL** rc=1 | 50 | 4.4 | 0 |
| test_ws9_census_valley (row 364) | c6f5dee3 | **FAIL** rc=1 | 72 | 3.3 | 0 |
| test_ws9_census_hamlet (row 365) | c6f5dee3 | **FAIL** rc=1 | 142 | 5.3 | 0 |
| test_waystone_stones (row 366) | c6f5dee3 | pass | 72 | 3.2 | 0 |
| test_w_craft_live (row 367) | c6f5dee3 | pass | 102 | 3.3 | 0 |
| test_w_ledger_goods (row 368) | c6f5dee3 | pass | 6 | 0.4 | 0 |
| test_w_fix_forge_live (row 369) | c6f5dee3 | **FAIL** rc=1 | 138 | 3.2 | 0 |
| test_w_ledger_herbs (row 370) | c6f5dee3 | pass | 183 | 3.6 | 0 |
| test_prop_collision (row 371) | c6f5dee3 | pass | 82 | 3.1 | 0 |
| test_prop_solids (row 372) | c6f5dee3 | pass | 34 | 2.2 | 0 |
| test_walk_round_live (row 373) | c6f5dee3 | pass | 128 | 3.1 | 0 |
| test_inn_purse (row 374) | c6f5dee3 | **FAIL** rc=1 | 145 | 4.8 | 0 |
| test_ws9b_casters (row 375) | c6f5dee3 | pass | 2 | 0.0 | 0 |
| test_hamlet_resident_lod (row 376) | 5ab9c11b | pass | 156 | 5.3 | 0 |
| test_hamlet_people_names (row 377) | c6f5dee3 | pass | 2 | 0.0 | 0 |
| test_vault_hero (row 378) | c6f5dee3 | pass | 48 | 4.0 | 0 |
| test_vault_journey (row 379) | c6f5dee3 | pass | 279 | 4.8 | 0 |
| test_vault_way_up (row 380) | c6f5dee3 | pass | 122 | 4.1 | 0 |
| test_drop_words (row 381) | 5ab9c11b | pass | 62 | 3.1 | 0 |
| test_health_and_minute (row_357_alone) | 5ab9c11b | **FAIL** rc=1 | 223 | 3.5 | 0 |
| test_health_and_minute (trunk_818bd4e4) | 818bd4e4 | **FAIL** rc=1 | 263 | 3.7 | 0 |
| test_ws9_census_inn (trunk_818bd4e4) | 818bd4e4 | pass | 48 | 4.0 | 0 |
| test_ws9_census_inn (row_363_alone) | 5ab9c11b | **FAIL** rc=1 | 40 | 4.2 | 0 |
| test_ws9_census_valley (trunk_818bd4e4) | 818bd4e4 | **FAIL** rc=1 | 76 | 3.3 | 0 |
| test_ws9_census_valley (row_364_alone) | 5ab9c11b | **FAIL** rc=1 | 68 | 3.3 | 0 |
| test_ws9_census_hamlet (trunk_818bd4e4) | 818bd4e4 | pass | 120 | 5.3 | 0 |
| test_ws9_census_hamlet (row_365_alone) | 5ab9c11b | **FAIL** rc=1 | 118 | 5.2 | 0 |
| test_w_fix_forge_live (trunk_818bd4e4) | 818bd4e4 | **FAIL** rc=1 | 138 | 3.2 | 0 |
| test_w_fix_forge_live (row_369_alone) | 5ab9c11b | **FAIL** rc=1 | 130 | 3.2 | 0 |
| test_inn_purse (trunk_818bd4e4) | 818bd4e4 | **FAIL** rc=1 | 122 | 5.0 | 0 |
| test_inn_purse (row_374_alone) | 5ab9c11b | **FAIL** rc=1 | 122 | 5.1 | 0 |

**test_health_and_minute (row 357)** @ c6f5dee3 (rc=1, 267 s)
```
  FAIL HM2 the Chronicle's next hour comes at 19:00  [900, 960, 960, 1141.0]
HEALTH AND MINUTE: FAIL (5 checks, 1 failed)
```

**test_ws9_census_inn (row 363)** @ c6f5dee3 (rc=1, 50 s)
```
  [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
  [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
  [FAIL][materials] materials = 17 (budget 15)
  [FAIL][materials] materials = 17 (budget 15)
```

**test_ws9_census_valley (row 364)** @ c6f5dee3 (rc=1, 72 s)
```
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```

**test_ws9_census_hamlet (row 365)** @ c6f5dee3 (rc=1, 142 s)
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
```

**test_w_fix_forge_live (row 369)** @ c6f5dee3 (rc=1, 138 s)
```
  [FAIL] [F2] WORTH: the piece's worth follows that cost and its quality; the smith pays the offer on the card -- [{ "offer": -1, "paid": 178, "fair": 178, "cost": 157, "town_cost": 157, "q": 0.627 }, { "offer": -1, "paid": 177, "fair": 177, "cost": 157, "town_cost": 157, "q": 0.62 }, { "offer": -1, "paid": 133, "fair": 179, "cost": 157, "town_cost": 157, "q": 0.631 }]
```

**test_inn_purse (row 374)** @ c6f5dee3 (rc=1, 145 s)
```
  [FAIL] [IP09] a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none) -- control: 0 holders, warrant false | inn theft from Tobble Brask -> Belorgard deed (victim 0, witnesses []); a day later 0 holders;  (hops 0, from ): ""; warrant: none
  FAILURE: [IP09] a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none) -- control: 0 holders, warrant false | inn theft from Tobble Brask -> Belorgard deed (victim 0, witnesses []); a day later 0 holders;  (hops 0, from ): ""; warrant: none
```

**test_health_and_minute (row_357_alone)** @ 5ab9c11b (rc=1, 223 s)
```
  FAIL HM2 the Chronicle's next hour comes at 19:00  [900, 960, 960, 1141.0]
HEALTH AND MINUTE: FAIL (5 checks, 1 failed)
```

**test_health_and_minute (trunk_818bd4e4)** @ 818bd4e4 (rc=1, 263 s)
```
  FAIL HM2 the Chronicle's next hour comes at 19:00  [900, 960, 960, 1141.0]
HEALTH AND MINUTE: FAIL (5 checks, 1 failed)
```

**test_ws9_census_inn (row_363_alone)** @ 5ab9c11b (rc=1, 40 s)
```
  [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
  [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
  [FAIL][materials] materials = 17 (budget 15)
  [FAIL][materials] materials = 17 (budget 15)
```

**test_ws9_census_valley (trunk_818bd4e4)** @ 818bd4e4 (rc=1, 76 s)
```
  [FAIL][estimate_start_view] estimate_start_view = 51 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 51 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 67 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 67 (budget 48)
  [FAIL][geometry] geometry = 59 (budget 49)
  [FAIL][geometry] geometry = 59 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 60 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 60 (budget 50)
```

**test_ws9_census_valley (row_364_alone)** @ 5ab9c11b (rc=1, 68 s)
```
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```

**test_ws9_census_hamlet (row_365_alone)** @ 5ab9c11b (rc=1, 118 s)
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
```

**test_w_fix_forge_live (trunk_818bd4e4)** @ 818bd4e4 (rc=1, 138 s)
```
  [FAIL] [F2] WORTH: the piece's worth follows that cost and its quality; the smith pays the offer on the card -- [{ "offer": -1, "paid": 178, "fair": 178, "cost": 157, "town_cost": 157, "q": 0.627 }, { "offer": -1, "paid": 177, "fair": 177, "cost": 157, "town_cost": 157, "q": 0.62 }, { "offer": -1, "paid": 133, "fair": 179, "cost": 157, "town_cost": 157, "q": 0.631 }]
```

**test_w_fix_forge_live (row_369_alone)** @ 5ab9c11b (rc=1, 130 s)
```
  [FAIL] [F2] WORTH: the piece's worth follows that cost and its quality; the smith pays the offer on the card -- [{ "offer": -1, "paid": 178, "fair": 178, "cost": 157, "town_cost": 157, "q": 0.627 }, { "offer": -1, "paid": 177, "fair": 177, "cost": 157, "town_cost": 157, "q": 0.62 }, { "offer": -1, "paid": 133, "fair": 179, "cost": 157, "town_cost": 157, "q": 0.631 }]
```

**test_inn_purse (trunk_818bd4e4)** @ 818bd4e4 (rc=1, 122 s)
```
  [FAIL] [IP09] a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none) -- control: 0 holders, warrant false | inn theft from Tobble Brask -> Belorgard deed (victim 0, witnesses []); a day later 0 holders;  (hops 0, from ): ""; warrant: none
  FAILURE: [IP09] a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none) -- control: 0 holders, warrant false | inn theft from Tobble Brask -> Belorgard deed (victim 0, witnesses []); a day later 0 holders;  (hops 0, from ): ""; warrant: none
```

**test_inn_purse (row_374_alone)** @ 5ab9c11b (rc=1, 122 s)
```
  [FAIL] [IP09] a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none) -- control: 0 holders, warrant false | inn theft from Tobble Brask -> Belorgard deed (victim 0, witnesses []); a day later 0 holders;  (hops 0, from ): ""; warrant: none
  FAILURE: [IP09] a theft in the Flagon is known in Belorgard the next day: a second-hand line naming its source (control trip: none) -- control: 0 holders, warrant false | inn theft from Tobble Brask -> Belorgard deed (victim 0, witnesses []); a day later 0 holders;  (hops 0, from ): ""; warrant: none
```

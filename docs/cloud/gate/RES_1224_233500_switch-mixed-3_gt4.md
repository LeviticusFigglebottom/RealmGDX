# Result 1224_233500_switch-mixed-3_gt4 (part, 00:30 UTC, 2 to come)
- branch: claude/cloud-t-switch; run on 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 6 not green; SCRIPT ERROR 0

**Taken by GT4: test_ws3_talk, test_ws3_valley_talk_live, test_martas_room, test_health_and_minute, test_talk_face_valley, test_ws9_census_valley, test_ws9_census_hamlet, test_walk_round_live, test_vault_hero.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

**test_ws3_talk, 17 of 19: not the switch's; the same two rows with REALM_REGION=0.** T3: the clerk now has an errand of his own to give first (the carters' guild's timber); his request line tells that one, and "I'll take it on" takes `errand_guild_timber`, while the row still looks for the board's work ("The Empty Sacks of Selomar"). It was green on c6f5dee3 (23 Dec). By the log nothing is broken for a player; the row wants the newer order. (An earlier line here said that nothing came into the journal: that was wrong.)

**test_ws9_census_valley: not the switch's, known before it:** the four counts are the same with REALM_REGION=0 (start view 66 of 35, worst heading 81 of 48, geometry 72 of 49, mesh surfaces 73 of 50).
**test_ws9_census_hamlet:** one material too many (10 of 9), as on the playtest build of 23 December (core row 365); its row with REALM_REGION=0 follows.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ws3_talk | - | RED (exit 1) | 39 | 2.6 | 0 | - | 4d04747b |
| test_ws3_talk.REALM_REGION=0 | - | RED (exit 1) | 43 | 2.6 | 0 | - | 4d04747b |
| test_ws3_valley_talk_live | - | PASS | 103 | 3.6 | 0 | 1415 | 4d04747b |
| test_martas_room | - | PASS | 106 | 5.2 | 0 | 1414 | 4d04747b |
| test_health_and_minute | - | PASS | 267 | 4.1 | 0 | 2828 | 4d04747b |
| test_talk_face_valley | - | PASS | 82 | 3.8 | 0 | 1414 | 4d04747b |
| test_ws9_census_valley | - | RED (exit 1) | 85 | 3.7 | 0 | 1414 | 4d04747b |
| test_ws9_census_hamlet | - | RED (exit 1) | 152 | 5.6 | 0 | 1414 | 4d04747b |
| test_ws9_census_valley.REALM_REGION=0 | - | RED (exit 1) | 67 | 3.6 | 0 | 1414 | 4d04747b |
| test_ws9_census_hamlet.REALM_REGION=0 | - | RED (exit 1) | 155 | 5.7 | 0 | 1414 | 4d04747b |

test_ws3_talk, the failing lines:
```
CHECK FAIL T3 the clerk's request hook names the work on the board and offers to take it The Empty Sacks of Selomar
CHECK FAIL T3 "I'll take it on" accepts it via accept_from_hook into the journal ["errand_guild_timber", ""]
```

test_ws3_talk.REALM_REGION=0, the failing lines:
```
CHECK FAIL T3 the clerk's request hook names the work on the board and offers to take it The Empty Sacks of Selomar
CHECK FAIL T3 "I'll take it on" accepts it via accept_from_hook into the journal ["errand_guild_timber", ""]
```

test_ws9_census_valley, the failing lines:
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

test_ws9_census_hamlet, the failing lines:
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
```

test_ws9_census_valley.REALM_REGION=0, the failing lines:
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

test_ws9_census_hamlet.REALM_REGION=0, the failing lines:
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
```

To come: test_walk_round_live, test_vault_hero

# Result 1230_124538_worldgen_gt4 (final)
- branch: claude/prod-country-b11-mend; run on d04094e8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 16 pass, 3 not green; SCRIPT ERROR 0

**FINAL, points 1 and 5 on d04094e8.**
- **Point 1: ten of eleven green, among them the new test_no_lawn.** test_settlement_planner is red by its clock alone: 463.6 ms a settlement against 400, with three jobs beside it. Whether it is dearer is measured in 1230_132037 (GT4, six runs alone, going on now).
- **Point 5: six of seven green, as at GT9,** who has them all with their times: only test_place_room is red, one place of 545 (GT9: place_hillfort_-544_-352 in seed 13, 0.9 m over its land). Times here, on a fuller box: test_place_room 1006 s, test_pass_pages_kept 748 s, test_place_ground 620 s, test_kept_ground_newer 486 s, test_parish 307 s, test_lay_work 170 s, test_snow_cover 61 s. None near half an hour.
- Point 6 is GT3's (116 of 116 green). GT4's own run of the gates was stopped at 103 green, none red, for the measurement.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_lawn, listed | - | PASS | 107 | 3.0 | 0 | - | d04094e8 |
| test_every_script_loads, listed | - | PASS | 229 | 3.0 | 0 | - | d04094e8 |
| test_settlement_dress, listed | - | PASS | 235 | 3.1 | 0 | - | d04094e8 |
| test_quarter_edge, listed | - | PASS | 89 | 3.0 | 0 | - | d04094e8 |
| test_settlement_planner, listed | - | RED (exit 1) | 528 | 3.1 | 0 | - | d04094e8 |
| test_quarters, listed | - | PASS | 470 | 3.2 | 0 | - | d04094e8 |
| test_street_net, listed | - | PASS | 155 | 3.1 | 0 | - | d04094e8 |
| test_place_works, listed | - | PASS | 228 | 3.1 | 0 | - | d04094e8 |
| test_rooms_audit, listed | - | PASS | 85 | 3.0 | 0 | - | d04094e8 |
| test_homes_inside, listed | - | PASS | 202 | 3.1 | 0 | - | d04094e8 |
| test_snow_cover, listed | - | PASS | 61 | 3.0 | 0 | - | d04094e8 |
| test_lay_work, listed | - | PASS | 170 | 3.1 | 0 | - | d04094e8 |
| test_quarter_edge_places, listed | - | PASS | 955 | 3.2 | 0 | - | d04094e8 |
| test_kept_ground_newer, listed | - | PASS | 486 | 4.8 | 0 | - | d04094e8 |
| test_place_ground, listed | - | PASS | 620 | 3.1 | 0 | - | d04094e8 |
| test_pass_pages_kept, listed | - | PASS | 748 | 3.2 | 0 | - | d04094e8 |
| test_parish, listed | - | PASS | 307 | 3.2 | 0 | - | d04094e8 |
| data_tools, whole | - | RED (exit -15) | 2663 | 2.9 | 0 | - | d04094e8 |
| test_place_room, listed | - | RED (exit 1) | 1006 | 3.9 | 0 | - | d04094e8 |

test_settlement_planner, listed, the failing lines:
```
FAIL the planner costs 463.6 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```

data_tools, whole, the failing lines:
```
  R104 ui/out_of_play.json $.house_sims.royal_mint.joined_into: joined_into 'money_changer' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.pillar_sims.mint.joined_into: joined_into 'money_changer' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.house_sims.troupe.joined_into: joined_into 'theatre' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)
  R104 ui/out_of_play.json $.pillar_sims.troupes.joined_into: joined_into 'theatre' is not a MatterSim material (magic/monster/crafting materials or magic base_materials_assumed)

Summary by rule: R104/warn=30
datalint: 950 files in 39.34 s; 0 errors, 30 warnings, 0 info (22 known errors hidden by the baseline)
-- PASS: datalint data (baseline) (40 s)

== mod_lint tests
........................................................................ [ 36%]
...................................................
```

test_place_room, listed, the failing lines:
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 1 faults
SUMMARY 1 FAILED
```

# Result 1222_151417_worldgen
- branch: claude/prod-worldgen2 @ 4a13c0750556e51cb00bf6d178ae898668a1f406; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME; Godot suites are direct runs (not rows in run_godot_headless_ci.ps1)
- test_ways_ridden set=0..4 not run here: REQ_1222_155847 (a3ad0309) asks set=0 and set=4 on the newer commit, so they run there.

| suite | verdict | seconds |
|---|---|---|
| test_culture_forms | PASS | 31 |
| test_settlement_dress | PASS | 35 |
| test_settlement_placement | PASS | 66 |
| test_settlement_people | PASS | 30 |
| test_settlement_looks | PASS | 39 |
| test_settlement_services | PASS | 84 |
| test_region_lay | PASS | 61 |
| test_town_variants | PASS | 19 |
| test_settlement_build | PASS | 172 |
| test_region_sites | PASS | 129 |
| test_m4_structures_in_game | PASS | 195 |
| test_settlement_tiers | PASS | 133 |
| test_region_pages | **FAIL** | 208 |
| test_settlement_doors | PASS | 307 |
| test_house_room | **FAIL** | 502 |
| data_tools | **FAIL** | 425 |
| test_m8_city_structures | NOT FOUND | - |

```
test_house_room   FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
test_region_pages FAIL Belorgard's shipped field cache is the one named with the region on and off (true), ... (f37e314f55ec0a2d; shipped -; ...)
data_tools        UNMAPPED entry point: game/tools/combat_anim/pose_dump.gd::_run (line 18, write, unknown) (+1: save_audit, inherited from trial-stage3)
```
- test_m8_city_structures: no such row in the .ps1 and no test_m8_city_structures.gd at this commit.
- settlement_dress passes here (2 seeds failed at bc60d395).
- SCRIPT ERROR: 0; engine orphans: none reported

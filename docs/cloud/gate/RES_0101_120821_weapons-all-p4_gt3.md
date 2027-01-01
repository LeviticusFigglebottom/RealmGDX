# Result 0101_120821_weapons-all-p4_gt3 (FINAL, 16:36 UTC, by GT3)
- branch: claude/prod-weapons-waster-p4 @ 25158f459; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Taken by GT3: test_homes_inside test_m5_structures_integrated test_m7_structures_integrated test_town_home_visits.** Elsewhere already: test_valley_life with RES_0101_112558_weapons-waster2-p4_gt3 (same sha); test_viewmodel_coverage and test_prop_solids green there on 31ef71c007; test_board_air and test_gear_on_back are asked again on the newer 8f9e2e3214.

**test_m5_structures_integrated RED in S6 alone (120 of 121), old and known:** the same row, word for word, on 30 Dec (RES_1230_000120, RES_1230_085631).

**test_m7_structures_integrated RED in M6 alone (115 of 116), the same check as m5's S6** (Chronicle SiteDescriptor: culture=hearthfolk mapped=fjordfolk); the suite has been red before this branch (6b9ea102, d139848c, 86ae59887d). **FINAL.**

2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_homes_inside | PASS | 138 | 3.6 | 2 |
| test_m5_structures_integrated | **red** | 329 | 3.6 | 1 |
| test_m7_structures_integrated | **red** | 362 | 3.6 | 1 |
| test_town_home_visits | PASS | 46 | 3.5 | 2 |

test_m5_structures_integrated:
```
  [FAIL] S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seed=987654 gore=full
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (278391 ms) -> FAIL ===
```

test_m7_structures_integrated:
```
  [FAIL] M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seeds=987654/123456
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (311096 ms) -> FAIL ===
```

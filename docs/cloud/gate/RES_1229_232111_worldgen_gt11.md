# Result 1229_232111_worldgen_gt11 (final, 02:23 UTC, by GT11)
- branch: claude/prod-worldgen-r29 @ 62c9a3d8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **22 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 00:50 UTC: all suites of the request, and the comparison of the old countries (B 62c9a3d8 against A 86ae5988, whose sums are GT3's of claude/cloud-gt3-runner).

**Are old journeys' countries the same, bit for bit, on B = 62c9a3d8 and A = 86ae59887? YES, all six** (A's sums are GT3's, claude/cloud-gt3-runner sums_86ae59887; B laid here):
```
s6 r2: A 1908, B 1914 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s1 r0: A 2461, B 2467 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s1 r1: A 5229, B 5241 sums; differ 0, only A 0, only B 0 beside 12 shape/own_houses {}
s1 r2: A 2670, B 2676 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s6 r0: A 1659, B 1665 sums; differ 0, only A 0, only B 0 beside 6 shape/own_houses {}
s6 r1: A 6470, B 6490 sums; differ 0, only A 0, only B 0 beside 20 shape/own_houses {}
```
On B only: the expected shape and own_houses of the places, nothing else.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| country_sums_B_s6_r2 | 62c9a3d8 | pass | 103 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | 62c9a3d8 | pass | 122 | 3.1 | 0 | 0 | 1 |
| test_region_plan | 62c9a3d8 | pass | 68 | 3.1 | 0 | 1 | 2 |
| test_village_ground | 62c9a3d8 | pass | 95 | 3.1 | 0 | 0 | 2 |
| test_quarter_things | 62c9a3d8 | pass | 67 | 3.1 | 0 | 0 | 2 |
| test_quarter_edge | 62c9a3d8 | pass | 46 | 3.1 | 0 | 0 | 2 |
| test_quarters | 62c9a3d8 | pass | 184 | 3.3 | 0 | 0 | 2 |
| country_sums_B_s1_r0 | 62c9a3d8 | pass | 83 | 3.3 | 0 | 0 | 2 |
| country_sums_B_s1_r2 | 62c9a3d8 | pass | 85 | 3.3 | 0 | 0 | 2 |
| country_sums_B_s6_r0 | 62c9a3d8 | pass | 75 | 3.3 | 0 | 0 | 2 |
| test_hamlets_whole | 62c9a3d8 | pass | 87 | 3.2 | 0 | 0 | 2 |
| country_sums_B_s1_r1 | 62c9a3d8 | pass | 147 | 3.3 | 0 | 0 | 2 |
| country_sums_B_s6_r1 | 62c9a3d8 | pass | 175 | 3.3 | 0 | 0 | 2 |
| test_place_works | 62c9a3d8 | pass | 123 | 3.2 | 0 | 0 | 2 |
| test_settlement_dress | 62c9a3d8 | pass | 94 | 3.2 | 0 | 0 | 2 |
| test_parish | 62c9a3d8 | pass | 168 | 3.1 | 0 | 0 | 2 |
| test_settlement_animals | 62c9a3d8 | pass | 63 | 3.2 | 0 | 0 | 2 |
| test_biome_looks | 62c9a3d8 | pass | 83 | 3.0 | 0 | 0 | 2 |
| test_place_signs | 62c9a3d8 | pass | 101 | 3.2 | 0 | 0 | 2 |
| test_settlement_planner | 62c9a3d8 | pass | 286 | 3.2 | 0 | 0 | 2 |
| test_quarter_edge_places | 62c9a3d8 | pass | 318 | 3.3 | 0 | 0 | 2 |
| test_country_holds | 62c9a3d8 | pass | 468 | 7.6 | 0 | 0 | 1 |

# Result 1230_010606_weapons-fin3_gt11b (part, 2 to come, 04:02 UTC, by GT11's second session)
- branch: claude/prod-weapons-r29 @ cd1346cdde; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **7 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with 1229_234057_weapons-steel (8bb0df89), 1229_235736_weapons-sparks (4512f289) and 1230_004351_weapons-look2 (9e9ed538): all are in this one.

Still to come: test_overhaul_p6b_live_combat, test_sk_finesse

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_combat_feedback_vfx | cd1346cdde | pass | 1 | 0 | 0 | 0 | 2 |
| test_combat_feel_integrated | cd1346cdde | pass | 30 | 3.1 | 0 | 1 | 2 |
| test_combat_impact_feel | cd1346cdde | pass | 32 | 3.1 | 0 | 0 | 1 |
| test_blood | cd1346cdde | pass | 33 | 3.1 | 0 | 0 | 1 |
| test_drop_words | cd1346cdde | pass | 104 | 4.3 | 0 | 0 | 2 |
| test_every_script_loads | cd1346cdde | pass | 106 | 3.1 | 0 | 0 | 2 |
| test_weapon_fit | cd1346cdde | pass | 47 | 3.1 | 0 | 0 | 2 |
| test_impact_feel | cd1346cdde | no such suite on this commit |  |  |  |  |  |
| test_overhaul_p2_perf_and_viewmodel | cd1346cdde | RED | 33 | 3.1 | 0 | 0 | 2 |
| test_overhaul_p2_perf_and_viewmodel (run 2, alone) | cd1346cdde | RED | 31 | 3.1 | 0 | 0 | 0 |

### test_overhaul_p2_perf_and_viewmodel, run 1: RED (exit 1)
```
FAIL [dll.realm_voxel_bin_mirror_identical]
--- last lines

FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_DIGEST: 2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
OVERHAUL_P2_TESTS: passed=165 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
```

### test_overhaul_p2_perf_and_viewmodel, run 2: RED (exit 1)
```
FAIL [dll.realm_voxel_bin_mirror_identical]
--- last lines

FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_DIGEST: 2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
OVERHAUL_P2_TESTS: passed=165 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
```

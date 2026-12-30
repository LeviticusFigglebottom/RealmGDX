# Result 1230_010606_weapons-fin3_gt11b (whole, 04:27 UTC, by GT11's second session)
- branch: claude/prod-weapons-r29 @ cd1346cdde; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **7 pass, 4 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with 1229_234057_weapons-steel (8bb0df89), 1229_235736_weapons-sparks (4512f289) and 1230_004351_weapons-look2 (9e9ed538): all are in this one.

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
| test_overhaul_p6b_live_combat | cd1346cdde | RED | 107 | 6.3 | 0 | 2 | 1 |
| test_overhaul_p6b_live_combat (run 2, beside 1) | cd1346cdde | RED | 107 | 6.3 | 0 | 2 | 1 |
| test_sk_finesse | cd1346cdde | RED | 349 | 4.7 | 0 | 1 | 2 |
| test_sk_finesse (run 2, beside 1) | cd1346cdde | RED | 334 | 4.8 | 0 | 1 | 1 |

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

### test_overhaul_p6b_live_combat, run 1: RED (exit 1)
```
[FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
--- last lines
==========================================================================
PHASE6B_LIVE_COMBAT_DIGEST=c5b3da5ed225b353f0aeb29da55a291c5502dcb08e6d2eff1fad3dcac6333f0b
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
==========================================================================
```

### test_overhaul_p6b_live_combat, run 2: RED (exit 1)
```
[FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
--- last lines
==========================================================================
PHASE6B_LIVE_COMBAT_DIGEST=c5b3da5ed225b353f0aeb29da55a291c5502dcb08e6d2eff1fad3dcac6333f0b
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
==========================================================================
```

### test_sk_finesse, run 1: RED (exit 1)
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
--- last lines
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 } -> { "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 }]
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 11/12 passed
```

### test_sk_finesse, run 2: RED (exit 1)
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
--- last lines
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 } -> { "short.backstab_arc_deg": 30.0, "ranged.arrow_speed_mult": 1.2, "riding.call_radius_mult": 2.0 }]
PASS FIN11 zero orphan nodes after the launcher is torn down  [0]
SK FINESSE: 11/12 passed
```

test_overhaul_p2_perf_and_viewmodel: one row, dll.realm_voxel_bin_mirror_identical, and it is not this lane's. The committed game/bin/realm_voxel.windows.template_release.x86_64.dll was built anew on 23 December (dd69cb88), its copy in game_bin/ is still that of 18 December (4b832a67). The two differ in the same way on cloud-z-r29, cloud-au-r29, prod-slopes-r29, prod-ui-r29, prod-nature-b11 and prod-motion-r29. The game loads game/bin, so no player meets it; copying the file over (on the PC) turns the row green.

test_overhaul_p6b_live_combat: the one row P6B-03 (subviewports=1, none wanted) was red before this lane's commits as well (hub: 160fd36d, a95d2953, 0e608064 are red in this suite).

test_sk_finesse: 11 of 12, the same row beside others and alone, and it is the test's own fault. FIN4 asks that the toast equals the line call_far of mounts.json; valley_mounts.gd:1173 now adds a second sentence to it ("Maud's lads at Harrow's Stable fetch strays, ..."). The game does what the row is about: the horse stays idle, 232 m, x1.00. The test should ask that the toast begins with that line.

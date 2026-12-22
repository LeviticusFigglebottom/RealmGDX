# Result 1222_144511_dungeons
- branch: claude/fix-barrow-pieces @ 730d564129c6d4c52a6fbcb939bfe98d45f01788; base aee052b3 (its parent); Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 1500 s guard, 3 jobs on 4 cores; answered by GT3 (named in the lead's INBOX note of 10:40 ET)

14 of 15 PASS; the one red is the same on the base.

| suite | verdict | seconds | row/direct |
|---|---|---|---|
| test_barrow_halls | PASS: 11/11 PASS, 0 FAIL | 351 | direct |
| test_ws8_dungeon_occupants | PASS: 11/11 PASS, 0 FAIL | 81 | row |
| test_barrow_keeps_him | PASS: 4/4 PASS, 0 FAIL | 461 | row |
| test_m_battle_live | PASS: == test_m_battle_live: 29 passed, 0 failed == | 92 | direct |
| test_m_deeds_live | PASS: TEST m_deeds_live PASS (28 checks, 0 failed) | 59 | direct |
| test_m_warband_live | PASS: 40/40 | 68 | direct |
| test_p5_rank_manor_scene | **FAIL**: TEST p5_rank_manor_scene FAIL (20 checks, 1 failed) | 67 | direct |
| test_stall_manned | PASS: TEST stall_manned PASS (8 checks, 0 failed) | 23 | direct |
| test_valley_adaptive_music_backend | PASS: VALLEY ADAPTIVE MUSIC BACKEND: 13 checks, 0 failed | 25 | direct |
| test_valley_interact_pick | PASS: TEST valley_interact_pick PASS (10 checks, 0 failed) | 68 | direct |
| test_valley_m7_craft_property_faction_e2e | PASS: VALLEY M7 CRAFT/PROPERTY/FACTION E2E: 19 checks, 0 failed | 31 | direct |
| test_valley_m8_m11_world_depth_e2e | PASS: VALLEY M8/M11 WORLD DEPTH E2E: 16 checks, 0 failed | 35 | direct |
| test_valley_m9_spell_composer_backend | PASS: VALLEY M9 SPELL COMPOSER BACKEND: 16 checks, 0 failed | 30 | direct |
| test_overhaul_p4_valley_world | PASS: PHASE4_VALLEY_SUMMARY: passed=11 failed=0 total=11 | 91 | row |
| test_living_valley_integrated | PASS: LIVING_VALLEY_INTEGRATED ALL_PASS passed=29 failed=0 total=29 | 280 | direct |

- test_p5_rank_manor_scene: `CHECK FAIL the card's facts show the estate's numbers (treasury, raid risk) Queniathas Stead is yours for 240 coin.` Twice on this commit (in the job and alone) and the same on the base aee052b3 alone (20 checks, 1 failed): not this branch.
- test_overhaul_p4_valley_world P4-06 now passes: mesh_surfaces=94 (<= 120; trial-stage3 f9418cd2 had 173), multimeshes=475, shadow_sets=5; P4-06b barrow pieces: none shown from the square, the mill or the mouth.
- test_m_warband_live band tick 5.05 ms (timing, passes).
- SCRIPT ERROR: 0 in every suite; orphans: none reported (living_valley_integrated ALL_PASS).

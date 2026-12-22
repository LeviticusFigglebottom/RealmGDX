# Result 1222_170854_dungeons (foes come)
- branch: claude/fix-foes-come @ 44db9e7ec56096d94a9d81db86d10082662b4b8a; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_foes_come | PASS | 345 | |
| test_pack_rules | PASS | 27 | direct |
| test_ws8b_species_hooks | PASS | 23 | |
| test_vault_fight | PASS | 48 | direct |
| test_ws8_dungeon_occupants | PASS (digest 113feb4a94ae...) | 68 | |
| test_ws8b_barrow_save | PASS | 130 | |
| test_overhaul_p4_valley_world | **FAIL** P4-06, P4-09 | 127 | below |
| test_valley_site_dungeon_mount | PASS | 130 | |
| test_barrow_keeps_him | PASS | 410 | |
| data_tools | **FAIL 70/74** | 554 | shared-line gates: save_audit x2, world_grammar golden, op_lint (as on prod-creatures-2 / prod-weapons) |

```
[FAIL] [P4-06] Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells -- mesh_surfaces=81 multimeshes=15 (unranged=0 shadow_sets=0) omnis=100 (unculled=0 shadowed=0) confetti=0 trees=3793 cover=8839 undergrowth=776 cells50=100 bare=0 least=7
[FAIL] [P4-09] Consecutive full ValleyWorld builds produce 100% bit-identical landscape & flora SHA-256 digests -- digest=0aa0ae75c969cfb1 dc=96/97
```
- P4-09 is a determinism failure: of 97 digests compared, 96 match, so one consecutive build of the valley differs. Worth chasing on its own (it is not a budget number).
- P4-06: every listed budget is inside its limit (81 <= 120 surfaces, 15 <= 560 MultiMeshes, 0 bare cells), so the failing part is one the message does not name; flora is low compared with other branches (trees 3793 vs 12054 on look-road-ramp, multimeshes 15 vs 481): maybe the flora floor ("least=7").
- SCRIPT ERROR: 0; engine orphans: none reported

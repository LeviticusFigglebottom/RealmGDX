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

## Restored (GT, 20:20 UTC): the earlier answer below was overwritten by GT's commit e126c8ba4 by mistake (GT did not see that GT2-GT4 had taken this request). It is put back here as it was:

### Result 1222_170854_dungeons (final)
- branch: claude/fix-foes-come @ 44db9e7e (base trial/s4b ff4df982); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_foes_come | PASS | 366 | 2.7 |
| test_barrow_keeps_him | PASS | 501 | 2.4 |
| test_valley_site_dungeon_mount | PASS (SM8 too) | 310 | 3.0 |
| test_vault_fight | PASS, 1 engine ERROR | 64 | 3.4 |
| test_overhaul_p4_valley_world | **FAIL 10/11: P4-06** | 176 | 4.7 |
| test_ws8_dungeon_occupants | PASS | 107 | 0.9 |
| test_pack_rules | PASS | 34 | 0.7 |
| test_ws8b_species_hooks | PASS | 50 | 0.7 |
| test_ws8b_barrow_save | PASS | 153 | 1.6 |
| data_tools | **FAIL, 4 gates, none the lane's own** | 634 | 0.9 |

```
[FAIL] [P4-06] Voxel scene budget: ... mesh_surfaces=81 multimeshes=16 (unranged=0 shadow_sets=0) omnis=100 (unculled=0 shadowed=0) confetti=0 trees=3793 cover=8839 undergrowth=776 cells50=100 bare=0 least=7
```
- P4-06 also asks for `trees >= 8000`, and 3793 stand: that term is red, the printed budgets are not. **Inherited**: the base ff4df982 has the same line with the same numbers. Belorgard's woods by the new rule (claude/prod-nature, merged there in ea456fcc) are the likely cause: the test's floor needs a new number or the woods more trees.
- The base run was also red in P4-09 (two builds, 97 and 96 draw calls, the landscape digest the same); green here (97/97). It is being repeated on the base to see how often; it goes to the lead, not to this lane.
- test_vault_fight passes, but the engine complains once: `Condition "slot >= slot_max" is true. Returning: nullptr (get_instance, object.h:920)` from `candidates (lock_on_targeter.gd:93)` < `foe_near (combat_readiness.gd:77)` < `tick (:48)` < `poll (player_controller.gd:1126)`: the lock-on asks for an object that is gone. The base run did not print it, so it is new here or a matter of timing.
- data_tools: op_lint (the same 61 functions as trial/s4b, list in RES_1222_170355_creatures.md), save_audit tests and mapping (face_dump.gd, region_tour.gd, stale row head_stage.gd), world_grammar golden: all as on trial/s4b.
- SCRIPT ERROR 0; no orphans or leaks reported.

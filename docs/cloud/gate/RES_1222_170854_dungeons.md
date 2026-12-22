# Result 1222_170854_dungeons (final)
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

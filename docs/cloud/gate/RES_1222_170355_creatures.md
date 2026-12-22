# Result 1222_170355_creatures
- branch: claude/prod-creatures-2 @ 85b04ad6fa403478130466d47c64949be3e41204; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME
- your REQ_1222_175103_creatures (e0dce361) is queued

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_wild_monsters | PASS | 18 | direct |
| test_vault_warden_body | PASS | 6 | direct |
| test_creatures | PASS 911/911 | 105 | direct |
| data_tools | **FAIL 68/74** | 932 | 6 gates, below |

```
raw_rng_lint check + determinism_lint tests   ERROR R01 game/rig/figure/tools/bench_crowd.gd: 1 global RNG uses, baseline 0; use RealmRng
op_lint check                                 85 worker entries, 3821 functions reached, 105 open operators in 61 of them -> FAIL ("give the value a type before computing with it")
save_audit tests + mapping                    UNMAPPED game/rig/figure/tools/face_dump.gd::_run (line 115), UNMAPPED game/world/region/tools/region_tour.gd::_live_loop (line 247),
                                              STALE row (line 454) game/rig/figure/tools/head_stage.gd
world_grammar tests                           test_plan_is_deterministic_and_matches_golden (golden plan differs)
```
- none of these are in creature code: bench_crowd.gd / face_dump.gd are rig tools, op_lint is the new worker-typing gate, world_grammar and region_tour are worldgen's. They come with the line this branch merged; the lead's trial-stage3 core run will show which are already red there.
- SCRIPT ERROR: 0; engine orphans: none reported

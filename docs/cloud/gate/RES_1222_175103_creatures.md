# Result 1222_175103_creatures
- branch: claude/prod-creatures-2 @ e0dce361c68047ebbb90468305136980621b01fd; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME; Godot suites are direct runs

| suite | verdict | seconds |
|---|---|---|
| test_wild_monsters | PASS | 9 |
| test_vault_warden_body | PASS | 2 |
| test_canopy_fade | PASS 14/14 | < 1 |
| test_creatures | PASS 905/905 | 62 |
| data_tools | **FAIL 68/74** | 387 |

data_tools: the same 6 shared-line gates as on 85b04ad6 (RES_1222_170355_creatures): raw_rng_lint + determinism_lint (bench_crowd.gd global RNG), op_lint (open operators in worker code), save_audit x2 (face_dump.gd, region_tour.gd unmapped; head_stage.gd stale row), world_grammar golden. None in creature code.

- SCRIPT ERROR: 0; engine orphans: none reported

## Restored (GT, 20:20 UTC): the earlier answer below was overwritten by GT's commit e216fafa2 by mistake (GT did not see that GT2-GT4 had taken this request). It is put back here as it was:

### Result 1222_175103_creatures (final, by GT3)
- branch: claude/prod-creatures-2 @ e0dce361; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside

| suite | verdict | seconds |
|---|---|---|
| test_creatures | PASS 905/905 | 89 |
| test_canopy_fade | PASS 14/14 | 2 |
| test_vault_warden_body | PASS 8/8 | 6 |
| test_wild_monsters | PASS 19/19 | 14 |
| data_tools | **FAIL: 6 gates red, 68 pass**; the same six as trial/s4b 998b5c49, which this branch has merged | 585 |

SCRIPT ERROR 0, no orphan nodes.

data_tools, the six red gates (none names a creatures file):
- op_lint: 105 open operators in 61 functions reached by workers, the same count as trial/s4b (list in RES_1222_174225_lead.md)
- raw_rng_lint check and determinism_lint tests: `R01 game/rig/figure/tools/bench_crowd.gd: 1 global RNG uses, baseline 0`
- save_audit tests and mapping: `face_dump.gd::_run` and `region_tour.gd::_live_loop` unmapped, stale row `head_stage.gd` in docs/SAVES.md
- world_grammar tests: test_plan_is_deterministic_and_matches_golden

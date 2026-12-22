# Result 1222_175103_creatures
- branch: claude/prod-creatures-2 @ e0dce361c68047ebbb90468305136980621b01fd; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME; Godot suites are direct runs

| suite | verdict | seconds |
|---|---|---|
| test_wild_monsters | PASS | 9 |
| test_vault_warden_body | PASS | 2 |
| test_canopy_fade | PASS 14/14 | 0.4 (rounds to 0) |
| test_creatures | PASS 905/905 | 62 |
| data_tools | **FAIL 68/74** | 387 |

data_tools: the same 6 shared-line gates as on 85b04ad6 (RES_1222_170355_creatures): raw_rng_lint + determinism_lint (bench_crowd.gd global RNG), op_lint (open operators in worker code), save_audit x2 (face_dump.gd, region_tour.gd unmapped; head_stage.gd stale row), world_grammar golden. None in creature code.

- SCRIPT ERROR: 0; engine orphans: none reported

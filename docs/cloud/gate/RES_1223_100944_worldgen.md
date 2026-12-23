# Result 1223_100944_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-forms @ f3d5b9bd8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**data_tools: 94 gates pass, 5 fail, all of them by files this commit adds or touches:**
- save_audit (tests and mapping): `game/world/settlement/tools/peoples_table.gd::_run` (line 21, writes json) has no row in docs/SAVES.md.
- theme_lint (tests and check): `game/world/structures/door_fit.gd` 16 to 18 (smithy, bakery, brewery, barracks, manor twice) and `game/world/structures/harbour_props.gd` (7 times "iron", 48 colours in code).
- op_lint: 16 open operators in functions reached by worker threads (the operator race): harbour_props.gd `_boards` 137, `_jetty` 146 147 156, `_mole` 179, `_mole_head` 286, `_quay` 100 to 112, and people_walls.gd `pieces` 37 (== object).

**test_region_plan:** only the three RGN-D3 digests are red, and the branch has left the expected values empty; the new ones stand below, not blessed here.

**test_region_pages:** one row: Belorgard's shipped field cache is keyed otherwise than this branch's field (read this run from user:voxel_field_6c0f2325...bin, nothing shipped): to be baked again (`tools/ci/shipped_cache_check.sh --write`).

**test_settlement_tiers 20 of 21, seven places in towns of seeds 1 to 4** (a second run and one on the parent 837751e2 follow):
```
seed 1: settlement_hamlet_2_b3's door does not face its street (door 14.1 m, centre 16.0 m)
seed 1: settlement_hamlet_3_b3's door does not face its street (door 14.1 m, centre 16.0 m)
seed 2: a wall_post run stands on settlement_hamlet_1_b10
seed 2: settlement_hamlet_2_b3's door does not face its street (door 14.1 m, centre 16.0 m)
seed 3: a wall_post run stands on settlement_hamlet_1_b9
seed 3: settlement_hamlet_3_b3's door does not face its street (door 14.1 m, centre 16.0 m)
seed 4: settlement_hamlet_3_b3's door does not face its street (door 14.1 m, centre 16.0 m)
```

**test_house_room:** the known red of this lane and no new one: 2 of 20 imperial w3 cottages, the way to the bed_double under 0.9 m, the same as on prod-worldgen2 and on f3419da5 (22 December).

**On the parent 837751e2 test_settlement_tiers is green (21 of 21, 0 faults): the seven places above come with f3d5b9bd.**
A second run of test_settlement_tiers gives the same seven.

**test_settlement_placement: 250 faults, all one kind:** every piece of a harbour (quay_stone, quay_wattle, quay_log, lamp_post, crates, barrels, harbour_crane ...) names an owner that is not there, `harbour`. The check's list of owners does not know the harbour, or the planner writes no such owner; nothing else is loose or askew.

4 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1015 | 2.1 | 3 |
| test_culture_forms | PASS | 49 | 1.9 | 3 |
| test_house_room | **red** | 724 | 1.9 | 3 |
| test_region_lay | PASS | 96 | 1.9 | 2 |
| test_region_pages | **red** | 495 | 3.2 | 2 |
| test_region_plan | **red** | 58 | 1.9 | 3 |
| test_settlement_placement | **red** | 241 | 1.9 | 3 |
| test_settlement_tiers | **red** | 417 | 2.0 | 3 |
| test_settlement_tiers.on_parent_837751e2 | PASS | 392 | 2.0 | 3 |
| test_settlement_tiers.run2 | **red** | 446 | 1.9 | 3 |
| test_town_variants.on_58325f1f | PASS | 38 | 2.1 | 2 |

data_tools:
```
=================================== FAILURES ===================================
FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
-- FAIL: save_audit tests (9 s)
--check FAILED: 1 problem(s) in docs/SAVES.md
-- FAIL: save_audit mapping (--check docs/SAVES.md) (7 s)
=================================== FAILURES ===================================
FAILED tools/theme_lint/tests/test_theme_lint.py::test_repo_baseline_holds - ...
-- FAIL: theme_lint tests (11 s)
-- FAIL: theme_lint check (no new hardcoded theme nouns/palettes) (4 s)
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
-- FAIL: op_lint check (no open operators in worker code) (76 s)
FAILED: save_audit tests
FAILED: save_audit mapping (--check docs/SAVES.md)
FAILED: theme_lint tests
FAILED: theme_lint check (no new hardcoded theme nouns/palettes)
FAILED: op_lint check (no open operators in worker code)
```

test_house_room:
```
FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
SUMMARY 1 FAILED (120 homes)
```

test_region_pages:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (a361ccbc14d5c859; shipped -; read this run: on false, off false, user:voxel_field_6c0f2325527d6827f56e2045.bin and user:voxel_field_6c0f2325527d6827f56e2045.bin)
REGION PAGES: 1 FAILED
```

test_region_plan:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected  got 8504d1222d54211fc508de311977cd86ed0ea2d658f977f5a37633880be7a343
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected  got 058eb652f7445188d0d78f6e740b813473f304a90a0ba16e80f3b513904051fa
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected  got 88af352b57419fcb66b5b7e3fcf2719c6e308bcf7732560c028af0718f2bd737
```

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 250 faults { "prop": 250 }
SUMMARY 1 FAILED
```

test_settlement_tiers:
```
FAIL every town, city and metropolis of seeds 1 to 4 is sound (7 faults)
```

test_settlement_tiers.run2:
```
FAIL every town, city and metropolis of seeds 1 to 4 is sound (7 faults)
```

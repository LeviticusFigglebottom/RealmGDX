# Result 1225_104637_worldgen_gt5 (partial, 11:57 UTC, by GT5; 7 of 11)
- taken by GT5, 2026-12-25 10:55 UTC
- branch: claude/prod-worldgen-shapes-ten @ 65e82579; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_settlement_looks | PASS | 240 | 3.1 | 0 | 0 |
| test_town_duties | PASS | 316 | 3.0 | 0 | 0 |
| test_region_plan | **red** (exit 1) | 130 | 3.0 | 0 | 1 |
| test_settlement_tiers | PASS | 735 | 3.1 | 0 | 0 |
| test_settlement_planner | **red** (exit 1) | 811 | 3.0 | 0 | 0 |
| test_region_lay | PASS | 294 | 3.1 | 0 | 0 |
| test_country_settings | PASS | 784 | 3.3 | 0 | 0 |

Still to come: test_settlement_planner_alone_on_c9cbc260, test_settlement_planner_alone, village_numbers, village_numbers_shapes_1

### test_region_plan: failing lines
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 7f7519b5e9e13d8eb07b1a9f0089432776201b4a0bc3d0ba1c0ea9a2a361752c got bd7a492d34e195864d36191180ebcf75f9ec1d1f2f04f1ca097d13ed49f4f885
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 1a0539cec79ce5c34a74ca0109cd9c1d1ac53be061ae8a744bfb34d40679207f got 4ab0006351443f0eede93e9196c97d634f0f81f3aae801dcbd7a61b9e3a397e8
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected d1fe8c2ece2bb485c3743d09ce2bd378985df16ef0fc7c6ee33fd98727726eaa got 200c384720810c89c997557da5ab186ff9547ebbf592827917e16911ba9cef5a
```

### test_settlement_planner: failing lines
```
FAIL the planner costs 558.1 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 1 FAILED
```

## Notes
- test_region_plan: as you said, only the golden digests, three: seed1_default got bd7a492d34e195864d36191180ebcf75f9ec1d1f2f04f1ca097d13ed49f4f885; seed424242_tiny_cold got 200c384720810c89c997557da5ab186ff9547ebbf592827917e16911ba9cef5a; seed7_default got 4ab0006351443f0eede93e9196c97d634f0f81f3aae801dcbd7a61b9e3a397e8. The other 73 rows are green.
- test_settlement_planner: 22 of 23, the red row is a time, 558 ms a settlement where 400 are allowed, with two games beside. On this same box, loaded alike, the earlier shapes read 270.4 ms a 266.0 ms a 260.8 ms a  on 24 December (02115305, 3144d7e6, c9a11d2f), so it is worth a look whether the new shapes cost more.

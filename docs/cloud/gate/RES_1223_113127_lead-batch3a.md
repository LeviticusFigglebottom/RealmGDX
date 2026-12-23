# Result 1223_113127_lead-batch3a (part, 11:50 UTC)
- branch: claude/pc-one-batch3 @ 31a91c20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 1 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fix_forge | - | PASS | 123 | 2.9 | 0 | 122 | 31a91c20 |
| test_horse_ride | - | PASS | 28 | 2.0 | 0 | - | 31a91c20 |
| test_key_as_told | - | PASS | 83 | 3.1 | 0 | 122 | 31a91c20 |
| test_shots_fly_through | - | PASS | 59 | 3.0 | 0 | - | 31a91c20 |
| data_tools | - | RED (exit 1) | 785 | 2.2 | 0 | - | 31a91c20 |
| test_two_journeys | - | PASS | 383 | 3.3 | 0 | 610 | 31a91c20 |

data_tools, the failing lines:
```
15 passed in 0.87s
28 passed in 0.50s
321 passed in 2.06s
39 passed in 0.37s
19 passed in 0.23s
25 passed in 0.14s
21 passed in 0.15s
3 passed in 0.04s
FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
1 failed, 47 passed, 1 skipped in 6.36s
17 passed in 0.09s
23 passed, 1 skipped in 3.49s
50 passed in 18.24s
18 passed in 0.15s
19 passed in 0.14s
20 passed in 0.28s
10 passed in 0.05s
30 passed in 55.22s
11 passed in 0.55s
19 passed in 0.06s
5 passed in 0.02s
14 passed in 0.18s
18 passed in 66.09s (0:01:06)
22 passed in 0.16s
27 passed in 5.52s
15 passed in 0.10s
14 passed in 0.30s
14 passed in 0.42s
12 passed in 4.68s
407 passed in 30.38s
```

To come: test_valley_site_dungeon_mount, test_wild_keep_out, test_z_belorgard_fit, test_z_e_rule, test_home_land, test_valley_life

# Result 1224_203826_playtest-bake_gt3 (final, 20:44 UTC, by GT3)
- branch: claude/pc-playtest3 @ 80000c222; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The bake holds: test_shipped_cache 6 of 6, test_data_packs 569 of 569 (the two that GT5 had red on 31225bab for the missing inn), test_z_first_hour green, all on 80000c22.** 80000c22 differs from 31225bab in shipped_cache only. On 31225bab every suite of the gate that exists there is green (1224_200001_weapons: GT3 22, GT5, GT10; test_thrown_each is on another branch), and test_overhaul_p4_valley_world, test_continue_there and data_tools too (1224_201330_playtest, GT5, GT10).

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_z_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_data_packs | PASS | 145 | 2.3 | 2 |
| test_shipped_cache | PASS | 39 | 2.3 | 2 |
| test_z_first_hour | PASS | 179 | 3.1 | 2 |

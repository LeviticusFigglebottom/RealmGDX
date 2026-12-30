# Result 1229_235715_ui-second2_gt6 (complete, by GT6)
- branch: claude/prod-ui-r29-second @ 44c53e73; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_key_by_the_look, test_bout_and_guard, test_homes_inside, test_every_script_loads, 00:07 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_key_by_the_look | 44c53e73 | **FAIL** rc=1 | 263 | 4.6 | 0 |
| test_bout_and_guard | 44c53e73 | pass | 203 | 5.0 | 0 |
| test_homes_inside | 44c53e73 | pass | 100 | 3.3 | 0 |
| test_every_script_loads | 44c53e73 | pass | 120 | 3.2 | 0 |

**test_key_by_the_look** @ 44c53e73 (rc=1, 263 s)
```
CHECK FAIL KL1 the key is for what he looks at (166 things, 3082 places) 18 wrong ["home_look:cottage_back_nw:0 from 0, 1.4 m: home_look:cottage_back_nw:7, 0.64 m, 23 degrees", "home_look:cottage_back_nw:7 from 180, 1.4 m: home_look:cottage_back_nw:0, 0.64 m, 23 degrees", "home_look:cottage_s:4 from 45, 1.4 m: home_look:cottage_s:0, 0.86 m, 24 degrees", "home_look:cottage_n:7 from 45, 1.4 m: home_out:cottage_n, 0.24 m, 8 degrees", "home_look:cottage_n:5 from 270, 1.4 m: home_out:cottage_n, 0.68 m, 25 degrees", "home_look:cottage_sw:6 from 0, 1.1 m: home_look:cottage_sw:7, 0.45 m, 24 degrees", 
TEST key_by_the_look FAIL (11 checks, 1 failed)
```

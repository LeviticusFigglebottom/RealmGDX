# Result 0101_021541_dungeons-warn4_gt3 (FINAL, 04:11 UTC, by GT3)
- branch: claude/prod-dungeons-warning @ 1cda235f5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL: all five green on 1cda235f53, no SCRIPT ERROR.** By GT3. (test_db_first_room was begun once before and broken off by GT3 at 17 s for ROOMS' walls; the run below is whole.)

5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_delve_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_first_room | PASS | 731 | 4.5 | 1 |
| test_db_kinds_e2e | PASS | 129 | 4.8 | 1 |
| test_delve_e2e | PASS | 243 | 6.1 | 0 |
| test_delve_settings | PASS | 49 | 3.4 | 1 |
| test_every_script_loads | PASS | 124 | 3.3 | 2 |

# Result 1230_190233_dungeons-z2_gt12 (complete, by GT12, 19:13 UTC)
- branch: claude/prod-dungeons-r29-z @ e92107fb2a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **3 pass, 0 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

test_list_guard is no Godot suite: tools/ci/test_list_guard/test_list_guard.py, run by hand here (the script and its own unit tests, as data_tools_ci.sh has them).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_howe_rumour | e92107fb | pass | 60 | 3.3 | 0 | 1 |
| test_list_guard | e92107fb | pass | 0 | 0 | 0 | 2 |
| test_rumours_model | e92107fb | pass | 56 | 3.3 | 0 | 1 |

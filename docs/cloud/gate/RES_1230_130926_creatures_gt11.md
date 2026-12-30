# Result 1230_130926_creatures_gt11 (part, 4 to come, 13:20 UTC, by GT11)
- branch: claude/prod-creatures-b12-lords @ f885ecef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 13:10 UTC: all five suites.**

Still to come: test_big_foe_camera, test_every_script_loads, test_lord_bodies, test_wide_bodies

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_vault_warden_body | f885ecef | pass | 51 | 3.1 | 0 | 0 | 2 |

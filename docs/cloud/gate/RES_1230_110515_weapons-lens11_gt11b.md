# Result 1230_110515_weapons-lens11_gt11b (whole, 11:38 UTC, by GT11's second session)
- branch: claude/prod-weapons-lens11 @ 7842b0fe7b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **7 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:05 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_big_foe_camera | 7842b0fe7b | pass | 73 | 3.1 | 0 | 0 | 2 |
| test_camera_lock_mouse | 7842b0fe7b | pass | 43 | 3.2 | 0 | 0 | 2 |
| test_hero_framing | 7842b0fe7b | pass | 1 | 0 | 0 | 0 | 2 |
| test_tight_camera | 7842b0fe7b | pass | 109 | 3.1 | 0 | 0 | 2 |
| test_config_live_camera | 7842b0fe7b | pass | 151 | 4.4 | 0 | 0 | 2 |
| test_every_script_loads | 7842b0fe7b | pass | 146 | 3.2 | 0 | 0 | 2 |
| test_lock_sight | 7842b0fe7b | pass | 529 | 3.7 | 0 | 0 | 2 |
| test_vault_warden | 7842b0fe7b | no such suite on this commit |  |  |  |  |  |

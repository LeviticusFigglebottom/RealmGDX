# Result 1231_184401_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-p4; run on 4fff098c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 4 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ride_pose | - | PASS | 81 | 3.3 | 0 | - | 4fff098c |
| test_horse_gaits | - | PASS | 84 | 3.2 | 0 | - | 4fff098c |
| test_horse_ride | - | PASS | 94 | 3.2 | 0 | - | 4fff098c |
| test_saddle_pass | --fixed-fps 60 | PASS | 178 | 3.3 | 0 | - | 4fff098c |

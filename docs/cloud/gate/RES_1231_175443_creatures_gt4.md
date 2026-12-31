# Result 1231_175443_creatures_gt4 (FINAL)
- branch: claude/prod-creatures-p4; run on e8b0d16f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

test_ride_pose, test_horse_gaits and test_horse_ride: not run on e8b0d16f, the lane asks for them on 4fff098c (1231_184401_creatures-p4, taken by GT4).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_saddle_fight | --fixed-fps 60 | PASS | 97 | 3.4 | 0 | - | e8b0d16f |

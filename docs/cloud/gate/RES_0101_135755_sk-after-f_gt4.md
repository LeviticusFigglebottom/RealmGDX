# Result 0101_135755_sk-after-f_gt4 (FINAL)
- branch: claude/cloud-sk-after; run on 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 7 pass, 0 not green; SCRIPT ERROR 0

**First evening and talk on 070e4a28: first_evening_keys, first_evening_hall (15/15), orientation_live, one_truth, talk_scenes and first_lesson are green;** talk_stays runs.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_first_evening_keys | - | PASS | 355 | 6.6 | 0 | - | 070e4a28 |
| test_first_evening_hall | - | PASS | 389 | 5.6 | 0 | - | 070e4a28 |
| test_orientation_live | - | PASS | 358 | 5.2 | 0 | - | 070e4a28 |
| test_one_truth | - | PASS | 207 | 5.0 | 0 | - | 070e4a28 |
| test_talk_scenes | - | PASS | 210 | 6.3 | 0 | - | 070e4a28 |
| test_first_lesson | --fixed-fps 60 | PASS | 340 | 5.2 | 0 | - | 070e4a28 |
| test_talk_stays | - | PASS | 364 | 5.9 | 0 | 60 | 070e4a28 |

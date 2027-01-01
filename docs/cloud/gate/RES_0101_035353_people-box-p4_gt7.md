# RES 0101_035353_people-box-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:15 UTC. claude/prod-people-p4-join e2ba324c7. **Taken by GT7, 04:00 UTC: test_talk_after_a_farewell, test_trade_and_talk_small, test_talk_stays, test_first_evening_hall, test_talk_look.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

What was not begun at 04:07 UTC and is asked for in 0101_040223_people-final3-p4 (bcfec17e2) runs there; the rest runs on that commit too, as the table says.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_after_a_farewell | e2ba324c7 | pass | 36 | 3.5 | 0 |
| test_trade_and_talk_small | e2ba324c7 | pass | 135 | 4.7 | 0 |
| test_talk_look | bcfec17e2 | pass | 129 | 5.2 | yes |

# Result 1231_192004_people-menu2-p4_gt5 (partial, 22:03 UTC, by GT5; 2 of 12)
- taken by GT5, 2026-12-31 21:03 UTC
- branch: claude/prod-people-p4-menu @ 6b2a4c5a (the newest commit of the branch; asked was 2acc5f7c, on which only test_life_family_home ran); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_life_family_home | PASS | 336 | 4.8 | 0 | 1 |
| test_household_service | **red** (exit -15) | 1542 | 4.7 | 1 | 0 |

Still to come: test_household_service_on_the_asked_2acc5f7c, test_take_over_anyone, test_rumours_journey, test_onward_villages, test_villains_hear_journey, test_valley_mounts, test_flagon_night_counts, test_town_penance, test_hamlet_play, test_hamlet_board

### test_household_service: failing lines
```
CHECK FAIL HS02 his superior gives the day's work [22, "There\'s work up on the board that nobody has taken. Hear what Goodman Tull has to say, on the green. It can\'t wait longer than two days. "]
SCRIPT ERROR: Invalid access to property or key 'step' on a base object of type 'Dictionary'.
```

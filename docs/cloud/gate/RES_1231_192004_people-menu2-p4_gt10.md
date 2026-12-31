# Result 1231_192004_people-menu2-p4_gt10 (part, 12 to come, by GT10)
- branch: claude/prod-people-p4-menu @ d5184c24; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 1 red at the first run, 12 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

Run on the branch's tip d5184c24d7 (the request names 2acc5f7cea; GT3 and GT6 already answer on newer commits).
**Taken by GT10, 20:58 UTC: test_first_evening_keys, test_town_services_gate, test_town_givers, test_life_friends, test_life_companions, test_life_regard, test_life_regard_station, test_life_silence, test_valley_matters_3, test_pad_pages, test_text_fit_inn_talk, test_text_fit_world_cards, test_orientation_live, test_pleas_left.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | d5184c24 | **FAIL** rc=1 | 307 | 6.6 | 0 |
| test_town_givers | d5184c24 | pass | 265 | 5.2 | 0 |
| test_life_friends | d5184c24 | pass | 259 | 5.0 | 0 |

**test_first_evening_keys** @ d5184c24 (rc=1, 307 s)
```
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```

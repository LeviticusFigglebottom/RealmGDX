# RES 1225_023500_switch-country_gt7
- **FINAL**, GT7, 2026-12-25 21:49 UTC. claude/pc-country-on 5ab585d86. **Taken by GT7, 02:22 UTC: test_town_home_country, test_town_every_house, test_town_city_walk, test_town_joins_a, test_town_joins_b, test_town_three_days, test_town_towns_journey.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **8 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 8 suites.

- **`test_town_every_house`:** cut by this runner's 1800 s in its second town; town a is whole: 44 houses, every row green but EHa4: **The House of Winilda (Draamere) stood shut all day and nothing says why** (the bank's hours are named, hers are not). Towns b and c, run by themselves (`only=b`, `only=c`), are green, EHa4 of those two too. So one house in one town is all that is red.

## Red
- `test_town_every_house` rc 124 (guard: cut for time), 1802 s, 0 SCRIPT ERROR, peak 5023 MB, 2 beside at start
    - FAIL EHa4 Draamere: what was not used was shut all day by its hours or the rest day  [["bank 09-16"]; unexplained ["The House of Winilda"]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_town_home_country | 5ab585d86 | pass | 409 | 4.5 | yes |
| test_town_joins_a | 5ab585d86 | pass | 613 | 4.1 | yes |
| test_town_city_walk | 5ab585d86 | pass | 1663 | 4.2 | yes |
| test_town_joins_b | 5ab585d86 | pass | 973 | 4.1 | yes |
| test_town_three_days | 5ab585d86 | pass | 804 | 4.2 | yes |
| test_town_towns_journey | 5ab585d86 | pass | 1114 | 4.9 | yes |
| test_town_every_house -- only=b | 5ab585d86 | pass | 491 | 4.4 | yes |
| test_town_every_house -- only=c | 5ab585d86 | pass | 481 | 4.3 | yes |

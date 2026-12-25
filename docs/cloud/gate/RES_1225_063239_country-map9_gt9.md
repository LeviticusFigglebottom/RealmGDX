# Result 1225_063239_country-map9_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-ui-country-map @ d49463a6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 06:38 UTC: test_quest_where, test_kin_greets, test_merchant_shop, test_town_matter, test_town_three_days, test_town_home_journey, test_story_play_past.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_quest_where | d49463a6 | pass | 189 | 4.3 | 0 |
| test_merchant_shop | d49463a6 | pass | 215 | 4.5 | 0 |
| test_town_matter | d49463a6 | pass | 40 | 3.1 | 0 |
| test_town_three_days | d49463a6 | **FAIL** rc=1 | 215 | 4.3 | 0 |

**test_town_three_days** @ d49463a6 (rc=1, 215 s)
```
FAIL TD0 New Journey boots with the country, and it has a village  [{ "new_game_button": true, "experience_button": true, "knob:world.generator": true, "knob:settlement.size_distribution": true, "begin_button": true, "ok": true }]
```

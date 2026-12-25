# RES 1224_233500_switch-towns_gt7
- **FINAL**, GT7, 2026-12-25 19:49 UTC. claude/pc-country-on 4d04747b0 since 00:06 UTC, claude/cloud-t-switch d7bfed25c before (T, INBOX; every row says its commit), REALM_REGION unset (the open country ON). **Taken by GT7, 00:30 UTC the last of them: test_town_home_journey, test_town_trade_rooms, test_town_council_hall, test_town_council_session, test_town_brew_live, test_town_election_session, test_town_life_journey, test_cards_keep_their_word, test_town_givers, test_town_own_week, test_town_blessing_live, test_town_crisis_matters, test_town_crisis_unrest, test_town_crisis_over.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **14 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 12 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_town_home_journey | 4d04747b0 | pass | 274 | 4.3 | yes |
| test_town_trade_rooms | 4d04747b0 | pass | 300 | 4.1 | yes |
| test_town_council_session | 4d04747b0 | pass | 46 | 2.5 | 0 |
| test_town_brew_live | 4d04747b0 | pass | 155 | 3.9 | yes |
| test_town_election_session | 4d04747b0 | pass | 48 | 2.5 | 0 |
| test_town_council_hall | 4d04747b0 | pass | 290 | 4.3 | yes |
| test_town_life_journey | 4d04747b0 | pass | 276 | 3.9 | yes |
| test_cards_keep_their_word | 4d04747b0 | pass | 276 | 4.0 | yes |
| test_town_own_week | 4d04747b0 | pass | 367 | 4.1 | yes |
| test_town_givers | 4d04747b0 | pass | 401 | 4.2 | yes |
| test_town_crisis_matters | 4d04747b0 | pass | 413 | 4.4 | yes |
| test_town_blessing_live | 4d04747b0 | pass | 496 | 4.5 | yes |
| test_town_crisis_over | 4d04747b0 | pass | 393 | 4.4 | yes |
| test_town_crisis_unrest | 4d04747b0 | pass | 732 | 4.8 | yes |

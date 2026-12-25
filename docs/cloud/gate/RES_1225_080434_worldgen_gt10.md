# Result 1225_080434_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-kept-nine @ 99718066; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 08:08 UTC: test_country_kept, test_dungeon_roster, test_site_kept, test_db_mouths.** What is not named here is free.

**test_country_kept -- well is green: the three travelled journeys (seeds as printed by the test), saved by the first country's game, open in this one with every row good and no SCRIPT ERROR (414 s, 4.9 GB). test_db_mouths is green too.** test_dungeon_roster and test_site_kept (about 40 minutes) follow.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept -- well | 99718066 | pass | 414 | 4.9 | 0 |
| test_dungeon_roster | 99718066 | pass | 592 | 3.6 | 0 |
| test_site_kept | 99718066 | pass | 2266 | 3.8 | 0 |
| test_db_mouths | 99718066 | pass | 211 | 3.3 | 0 |


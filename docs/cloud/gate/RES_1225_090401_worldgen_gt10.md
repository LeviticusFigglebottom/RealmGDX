# Result 1225_090401_worldgen_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-worldgen-places @ 16d296f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 09:26 UTC: test_country_kept, test_wild_country_places, test_wild_country_nests, test_place_bodies_stand.** What is not named here is free.
test_country_kept is run plain: it opens all six journeys, the three of `-- well` among them.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept | 16d296f1 | pass | 562 | 5.0 | 0 |
| test_wild_country_places | 16d296f1 | pass | 1096 | 4.8 | 0 |
| test_wild_country_nests | 16d296f1 | pass | 401 | 4.5 | 0 |


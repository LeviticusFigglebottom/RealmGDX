# Result 1225_112436_perf-plan1_gt9 (complete, by GT9)
- branch: claude/prod-perf-plan @ 2834b2d2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

1 name(s) not on the branch, not run.

**Taken by GT9, 11:55 UTC: test_place_asks, test_places_apart, test_wild_country_places, test_country_settings, test_wild_country_nests, test_wild_scenic.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_asks | 2834b2d2 | pass | 112 | 3.2 | 0 |
| test_places_apart | 2834b2d2 | pass | 193 | 3.3 | 0 |
| test_wild_country_places | 2834b2d2 | pass | 1090 | 4.8 | 0 |
| test_country_settings | 2834b2d2 | **NOT RUN** | 0 |  | 0 |
| test_wild_country_nests | 2834b2d2 | pass | 447 | 4.8 | 0 |
| test_wild_scenic | 2834b2d2 | pass | 60 | 3.2 | 0 |

**test_country_settings** @ 2834b2d2 (rc=-2, 0 s)
```
no such suite on this commit
```

# RES 1225_120842_perf-plan9_gt7
- **FINAL**, GT7, 2026-12-25 21:38 UTC. claude/prod-perf-plan-b9 bed0d7cd3. **Taken by GT7, 12:13 UTC: test_every_script_loads, test_country_settings, test_country_kept, test_wild_country_places, test_place_asks.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- **Final: all five green;** `test_wild_country_places` was killed for memory the first time and is green the second.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | bed0d7cd3 | pass | 175 | 3.1 | 0 |
| test_country_settings | bed0d7cd3 | pass | 282 | 3.3 | 0 |
| test_country_kept | bed0d7cd3 | pass | 630 | 4.8 | yes |
| test_wild_country_places | bed0d7cd3 | pass | 1025 | 4.9 | yes |
| test_place_asks | bed0d7cd3 | pass | 97 | 3.1 | 0 |

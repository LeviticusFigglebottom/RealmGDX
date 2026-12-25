# RES 1225_120842_perf-plan9_gt7
- **in work, 2 to go**, GT7, 2026-12-25 12:43 UTC. claude/prod-perf-plan-b9 bed0d7cd3. **Taken by GT7, 12:13 UTC: test_every_script_loads, test_country_settings, test_country_kept, test_wild_country_places, test_place_asks.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

## Red
- `test_wild_country_places` rc -9 (killed, memory?), 556 s, 0 SCRIPT ERROR, peak 4736 MB, 1 beside at start
    - no FAIL line; last lines:
    -   [d2 07:50 +1010m] (-169,9) Belorgard Valley |  | (ten-minute mark) => doing:  | prompt '' | panel '' |  | slow 96 ms
    -     HITCH 12465 ms at d2 08:00 ()
    -   [d2 08:00 +1020m] (-197,50) Belorgard Valley |  | (ten-minute mark) => doing:  | prompt '' | panel '' |  | slow 12465 ms
    -     TOAST [d2 08:09] Found: The gibbet cage
    -   [d2 08:10 +1030m] (-252,52) Belorgard Valley |  | (ten-minute mark) => doing:  | prompt '' | panel '' | journal 11->12; markers +["The gibbet cage"] -[] | slow 55 ms
    -     TOAST [d2 08:14] Temperate Meadow. Grey and dry.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | bed0d7cd3 | pass | 175 | 3.1 | 0 |
| test_country_settings | bed0d7cd3 | pass | 282 | 3.3 | 0 |
| test_country_kept | bed0d7cd3 | pass | 630 | 4.8 | yes |

# RES 1230_141757_dungeons_gt7
- **in work, 3 to go**, GT7, 2026-12-30 14:47 UTC. claude/prod-dungeons-r29 b7c48b20f. **Taken by GT7, 14:19 UTC: test_site_composer, test_db_bosses_unit, test_last_procession; seeds 13, 14, 15; preset_check last_procession on this commit and on 7cbf20d4d.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_site_composer` rc 1, 296 s, 0 SCRIPT ERROR, peak 3845 MB, 1 beside at start
    - [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
    - SUMMARY: 53/54 PASS, 1 FAIL
- `preset_check_last_procession` rc 1, 115 s, 0 SCRIPT ERROR, peak 3842 MB, 1 beside at start
    - no FAIL line; last lines:
    -   walk: ok
    -   shortcut: ok
    -   space: ["L1 FIGHT_ROOM_TIGHT:L1R07:62<64"]
    -   view: ok
    -   play: ok
    - PRESET CHECK faults=2
- `preset_check_last_procession_on_7cbf20d4` rc 1, 117 s, 0 SCRIPT ERROR, peak 3842 MB, 2 beside at start
    - no FAIL line; last lines:
    -   walk: ok
    -   shortcut: ok
    -   space: ["L1 FIGHT_ROOM_TIGHT:L1R07:62<64"]
    -   view: ok
    -   play: ok
    - PRESET CHECK faults=2

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_db_bosses_unit | b7c48b20f | pass | 58 | 3.4 | 0 |
| test_last_procession | b7c48b20f | pass | 70 | 3.7 | 0 |

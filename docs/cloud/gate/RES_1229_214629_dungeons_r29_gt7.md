# RES 1229_214629_dungeons_r29_gt7
- **in work, 9 to go**, GT7, 2026-12-29 21:55 UTC. claude/prod-dungeons-r29 3606a976d. **Taken by GT7, 21:50 UTC: test_db_loot_catalog, test_db_barrow_e2e, test_db_boss_duels, test_site_dungeon_build.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_db_loot_catalog` does not exist on 3606a976d: not run.
- `test_site_dungeon_build` runs in seven parts, four of the 28 kinds each.
- **`test_site_puzzles_by_hand` is still free** (over 80 minutes whole).

## Red
- `test_db_barrow_e2e` rc 1, 191 s, 0 SCRIPT ERROR, peak 4861 MB, 1 beside at start
    - [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
    - [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
    - [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
    - SUMMARY: 8/11 PASS, 3 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet

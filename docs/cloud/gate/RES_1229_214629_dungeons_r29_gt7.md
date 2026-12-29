# RES 1229_214629_dungeons_r29_gt7
- **in work, 7 to go**, GT7, 2026-12-29 22:11 UTC. claude/prod-dungeons-r29 3606a976d. **Taken by GT7, 21:50 UTC: test_db_loot_catalog, test_db_barrow_e2e, test_db_boss_duels, test_site_dungeon_build.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_db_loot_catalog` does not exist on 3606a976d: not run.
- `test_site_dungeon_build` runs in seven parts, four of the 28 kinds each.
- **`test_site_puzzles_by_hand` is still free** (over 80 minutes whole).
- **`test_db_barrow_e2e`: BE1 is the known fault of the test (it asks for no open country; GT8, RES_1229_204721). BE2 and BE4 are new since 6079cd959, where GT8 had only BE1. Both ask for a notice on the HUD, and both came with the join of the ui lane: with a blade at work `valley_hud.gd` now lets one line stand and the others wait (`in_the_thick`, `_toast_waits`, five seconds after the last blow).**
  - BE2: he reads the tally and knows it; "Learnt: ..." does come, but about three game minutes later, after the row has looked (he had cut the webs with his blade just before). A question of the test's patience.
  - BE4: he gets the hoard (the row's own words show it), but **no notice "You take The Mound-King's Ring ..." is in the log at any time, before the test ends.** After the king's fall the player is not told what he took, or much too late. That one is worth a look. A likely place: `_toast_waits` keeps the first 4 waiting lines and drops the newest (`slice(0, TOAST_WAITING)`, valley_hud.gd:1237), so after a long fight what matters most, the hoard, falls off the end. Read, not proved.
  - Also in the log: Eadwulf's words "rises from the high seat ... Who comes to my hall unbidden?" are said twice, at 15:40 and at 15:47.

## Red
- `test_db_barrow_e2e` rc 1, 191 s, 0 SCRIPT ERROR, peak 4861 MB, 1 beside at start
    - [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
    - [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
    - [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
    - SUMMARY: 8/11 PASS, 3 FAIL
- `test_db_barrow_e2e` rc 1, 170 s, 0 SCRIPT ERROR, peak 4821 MB, alone
    - [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
    - [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
    - [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
    - SUMMARY: 8/11 PASS, 3 FAIL
- `test_site_dungeon_build:catacomb,cave,mine,ruin_hideout` rc -9 (killed, memory?), 267 s, 0 SCRIPT ERROR, peak 4779 MB, 2 beside at start
    - no FAIL line; last lines:
    -   [PASS] [D:catacomb] same plan same voxel_hash, next seed differs -- cc36863a14f1 / 2f1b6d56e44a
    -   [PASS] [X:catacomb] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 8951 ms (209399 cells) vs fast 1996 ms (209399 stands)
    -   [PASS] [W:cave] 4 seeds, 10 levels walk clean (styles { "organic": 10 }) -- build mean 17169 ms max 24130, walk mean 5810 ms max 8575, 72.4 s wall
    -   [PASS] [O:cave] every pack placed reachable in its room (or the nearest standable one), deterministic -- 105 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 2944 ms
    -   [PASS] [D:cave] same plan same voxel_hash, next seed differs -- 866d48aa574a / 87ca2d7b1bdb
    -   [PASS] [X:cave] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 16485 ms (233563 cells) vs fast 2844 ms (233563 stands)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_site_dungeon_build -- geode,ziggurat,blight,barrow | 3606a976d | pass | 410 | 4.9 | 0 |

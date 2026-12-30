# RES 1229_214629_dungeons_r29_gt7
- **FINAL**, GT7, 2026-12-30 15:36 UTC. claude/prod-dungeons-r29 3606a976d. **Taken by GT7, 21:50 UTC: test_db_loot_catalog, test_db_barrow_e2e, test_db_boss_duels, test_site_dungeon_build.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_db_loot_catalog` does not exist on 3606a976d: not run.
- `test_site_dungeon_build` runs in seven parts, four of the 28 kinds each: parts 1 to 4 on 3606a976d (the owner's next build came between); parts 5 to 7 on 1b989dd74, the newer commit asked for.
- **`test_site_puzzles_by_hand` is still free** (over 80 minutes whole).
- **`test_db_barrow_e2e`: BE1 is the known fault of the test (it asks for no open country; GT8, RES_1229_204721). BE2 and BE4 are new since 6079cd959, where GT8 had only BE1. Both ask for a notice on the HUD, and both came with the join of the ui lane: with a blade at work `valley_hud.gd` now lets one line stand and the others wait (`in_the_thick`, `_toast_waits`, five seconds after the last blow).**
  - BE2: he reads the tally and knows it; "Learnt: ..." does come, but about three game minutes later, after the row has looked (he had cut the webs with his blade just before). A question of the test's patience.
  - BE4: he gets the hoard (the row's own words show it), but **no notice "You take The Mound-King's Ring ..." is in the log at any time, before the test ends.** After the king's fall the player is not told what he took, or much too late. That one is worth a look. **Cause: see GT9 in RES_1229_222413_lead-core_gt9** (the fight's own lines wait before the find). My first guess, that only the newest line is dropped, is not enough: with room for 40 lines the row stays red.
  - Also in the log: Eadwulf's words "rises from the high seat ... Who comes to my hall unbidden?" are said twice, at 15:40 and at 15:47.
- **`test_db_boss_duels` DD2 is new: he who does not read the boss, and only swings, now beats two of them, the forge thrall in 28 s and the rime wight in 29 s** (a fight that goes the wrong way is fought twice before it counts). On 6079cd959 the whole suite was green (GT8, RES_1229_204721). DD1, the reader beats every boss, is green. So one of the joins between made these two too easy: the senses, the lord events, or motion's stagger and fall. Which one was not looked for. Took 1075 s.
- `test_site_dungeon_build`, beast_nest: one stair of seed 8919, tier 2, cannot be reached at its top (`STAIR_TOP_UNREACHABLE:K00:up`): the same red GT8 told on f4f250df9 (RES_1229_190308): still open on 1b989dd74.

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
- `test_db_boss_duels` rc 1, 1075 s, 0 SCRIPT ERROR, peak 5346 MB, 0 beside at start
    - [FAIL] DD2 the one who does not loses to every boss -- ["forge_thrall:won", "rime_wight:won"]
    - SUMMARY: 9/10 PASS, 1 FAIL
- `test_site_dungeon_build:crypt,dragon_roost,beast_nest,insect_hive` rc 1, 291 s, 0 SCRIPT ERROR, peak 4859 MB, 1 beside at start
    - [FAIL] [W:beast_nest] 4 seeds, 10 levels walk clean (styles { "den": 10 }) -- seed 8919 tier 2 L0: ["UNREACHABLE_LINK:K00@(381, 36, 416)", "STAIR_TOP_UNREACHABLE:K00:up"]
    - SUMMARY: 15/16 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_site_dungeon_build -- catacomb,cave,mine,ruin_hideout | 3606a976d | pass | 299 | 4.9 | 0 |
| test_site_dungeon_build -- geode,ziggurat,blight,barrow | 3606a976d | pass | 410 | 4.9 | 0 |
| test_site_dungeon_build -- sunken_temple,delve_hold,spire,sewer | 3606a976d | pass | 275 | 4.9 | 0 |
| test_site_dungeon_build -- warren,flooded_depth,lava_depth,lair | 3606a976d | pass | 357 | 4.9 | 0 |
| test_site_dungeon_build -- oubliette,smugglers_cove,haunted_manor,ice_cavern | 1b989dd74 | pass | 339 | 5.0 | 0 |
| test_site_dungeon_build -- fey_hollow,cult_shrine,siege_tunnel,vault_library | 1b989dd74 | pass | 312 | 4.8 | 0 |

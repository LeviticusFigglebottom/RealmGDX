# RES 1230_190233_dungeons-z2_gt7
- **FINAL**, GT7, 2026-12-30 20:28 UTC. claude/prod-dungeons-r29-z e92107fb2. **Taken by GT7, 19:03 UTC: test_every_script_loads, test_db_lord_ship, test_db_barrow_king, test_db_trophy, test_db_mouths, test_site_made, test_valley_site_dungeon_mount, test_site_composer, test_site_way_out.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 4 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- **`test_db_barrow_king` is red on e92107fb2: 24 of 28, the same to the digit in a second run, and the same to the digit on fc1ad3e4a. So it is not the king's guard and circling (612b42da0, c829324aa), as I had supposed here: it is older.** It is green on 6cde80064 and on 32988dd25 (GT8, today). The dodger does not beat him (132 s, dead, the king at 28%), the guarding one beats him in 29 s mostly by parries, no sweep came, and BF1 is red. On the preview's f777cb9e0 it is 26 of 28: only the dodger (76 s, the king at 20%) and BF1. **The first red is b1495e93d4, the commit right after the green b7c48b20f0; the table of all shas is in RES_1230_192806_dungeons-bk5_gt7.**
- `test_valley_site_dungeon_mount`: the first run was killed for memory (-9), beside a probe of mine: no verdict. It runs again alone.
- **`test_valley_site_dungeon_mount`, SM1 (red in both whole runs, and in a third with prints): slot 11 is the dragon's roost now** (kind dragon_roost, no preset, seed 95128562, level 0), and the walk says `UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)`: he cannot get to the set piece of room L0R04. All six rooms are reached. (On 6655e0bec7 the same slot held made_pumps_1 with a stair too narrow, GT11b: another place, another cause.)
- **The same suite, SM8 (what is left after `clear()`) is the test's, no leak: proven with prints.** `clear()` empties everything (`slots [] pending []` a frame later). But the hero still stands at mouth 11, and in the very next frame the game begins to build that level ahead for him again (`prefetch slot 11 level 0`); it is soon assembled and waits off the tree, as it should (`_pending {11: level 0, ready, DungeonSlot_11}`), and that is the whole level the test finds: 561 chunk shapes, the bestiary, the node. The test's loop "wait up to 60 s until nothing is loose" thus makes its own red whenever something else, such as a worker's block of the country, is loose in the first frame; when nothing is, it is green (one of my runs). In the run that let 45 s go by after `clear()` it is red with 564 loose. Mend in the test: take the hero away from the mouth before `clear()`, or leave out what hangs on `sd._pending`. (The second SM8 row falls with the first.)

## Red
- `test_db_barrow_king` rc 1, 126 s, 0 SCRIPT ERROR, peak 3949 MB, 1 beside at start
    - [FAIL] BK5 beaten by one whose answer is the dodge: 132 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 28%, phase 2, his blows { "dodged": 7 }, flanged_mace
    - [FAIL] BK5 beaten by one whose answer is the guard: 29 s, 78% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "missed": 1, "blocked": 2 }, flanged_mace
    - [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
    - [FAIL] BF1 planted: with blows that weigh nothing the stranger stands
    - SUMMARY: 24/28 PASS, 4 FAIL
- `test_db_barrow_king:x2` rc 1, 130 s, 0 SCRIPT ERROR, peak 3952 MB, 1 beside at start
    - [FAIL] BK5 beaten by one whose answer is the dodge: 132 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 28%, phase 2, his blows { "dodged": 7 }, flanged_mace
    - [FAIL] BK5 beaten by one whose answer is the guard: 29 s, 78% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "missed": 1, "blocked": 2 }, flanged_mace
    - [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
    - [FAIL] BF1 planted: with blows that weigh nothing the stranger stands
    - SUMMARY: 24/28 PASS, 4 FAIL
- `test_db_barrow_king:on_fc1ad3e4a` rc 1, 137 s, 0 SCRIPT ERROR, peak 3951 MB, 1 beside at start
    - [FAIL] BK5 beaten by one whose answer is the dodge: 132 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 28%, phase 2, his blows { "dodged": 7 }, flanged_mace
    - [FAIL] BK5 beaten by one whose answer is the guard: 29 s, 78% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "missed": 1, "blocked": 2 }, flanged_mace
    - [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
    - [FAIL] BF1 planted: with blows that weigh nothing the stranger stands
    - SUMMARY: 24/28 PASS, 4 FAIL
- `test_valley_site_dungeon_mount` rc -9 (killed, memory?), 165 s, 0 SCRIPT ERROR, peak 5842 MB, 1 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - --- region on, seed 1
    - region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
    - region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
    - region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
    -   [PASS] SM1 the valley is up with the region on
- `test_valley_site_dungeon_mount` rc 1, 439 s, 0 SCRIPT ERROR, peak 6580 MB, alone
    - [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
    - [FAIL] SM8 unmounting every level leaves no site node and no orphan Chunk_102 (CollisionShape3D), Chunk_70 (CollisionShape3D), Chunk_52 (CollisionShape3D), Chunk_189 (CollisionShape3D), Chunk_460 (CollisionShape3D), Chunk_427 (CollisionShape3D), Chunk_38 (CollisionShape3D), Chunk_98 (CollisionShape3D), Chunk_56 (CollisionShape3D), Chunk_79 (CollisionShape3D), Chunk_78 (CollisionShape3D), Chunk_58 (CollisionShape3D), 
    - [FAIL] SM8 two planted orphans are both counted (Chunk_102 (CollisionShape3D), Chunk_70 (CollisionShape3D), Chunk_52 (CollisionShape3D), Chunk_189 (CollisionShape3D), Chunk_460 (CollisionShape3D), Chunk_427 (CollisionShape3D), Chunk_38 (CollisionShape3D), Chunk_98 (CollisionShape3D), Chunk_56 (CollisionShape3D), Chunk_79 (CollisionShape3D), Chunk_78 (CollisionShape3D), Chunk_58 (CollisionShape3D), Chunk_57 (Collision
    - SUMMARY: 22/25 PASS, 3 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | e92107fb2 | pass | 127 | 3.3 | 0 |
| test_db_lord_ship | e92107fb2 | pass | 97 | 4.1 | 0 |
| test_db_trophy | e92107fb2 | pass | 220 | 4.1 | 0 |
| test_site_made | e92107fb2 | pass | 63 | 3.3 | 0 |
| test_db_mouths | e92107fb2 | pass | 284 | 3.5 | 0 |
| test_site_composer | e92107fb2 | pass | 283 | 3.8 | 0 |
| test_site_way_out | e92107fb2 | pass | 297 | 3.7 | 0 |

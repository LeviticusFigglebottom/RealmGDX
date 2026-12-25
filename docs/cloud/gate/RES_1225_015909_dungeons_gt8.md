# Result 1225_015909_dungeons_gt8 (final, 05:16 UTC, by GT8)
- branch: claude/prod-places@e523e50c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_site_puzzles [alone] | PASS | 0 | 228 | 0 | 0 |
| build_1 | **FAIL** | 1 | 407 | 0 | 0 |
| build_2 | **FAIL** | 1 | 396 | 0 | 0 |
| build_3 | PASS | 0 | 423 | 0 | 0 |
| build_4 | PASS | 0 | 742 | 0 | 0 |
| build_5 | **FAIL** | 1 | 734 | 0 | 0 |
| test_barrow_ways_round | PASS | 0 | 289 | 0 | 0 |
| test_db_bosses_unit | PASS | 0 | 54 | 0 | 0 |
| test_db_judge | PASS | 0 | 164 | 0 | 0 |
| test_db_kinds | PASS | 0 | 465 | 0 | 0 |
| test_db_loot_rules | PASS | 0 | 34 | 0 | 0 |
| test_db_site_after | **FAIL** | 1 | 53 | 0 | 0 |
| test_dungeon_space | **FAIL** | 1 | 2641 | 0 | 0 |
| test_lord_halls | **FAIL** | 1 | 679 | 0 | 0 |
| test_room_blueprints | PASS | 0 | 370 | 0 | 0 |
| test_site_closed | PASS | 0 | 1698 | 0 | 0 |
| test_site_content | PASS | 0 | 521 | 0 | 0 |
| test_site_dungeon_plan | PASS | 0 | 1422 | 0 | 0 |
| test_site_kept | **FAIL** | 1 | 3533 | 0 | 0 |
| test_site_presets | **FAIL** | 1 | 344 | 0 | 0 |
| test_wide_bodies | **FAIL** | 1 | 714 | 0 | 0 |

All 29 rows whole: `RES_1225_015909_dungeons_gt8_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**test_site_puzzles [alone]** (rc=0, 228 s)
```
  [PASS] [T1] the riddles' own runtime under 90 s -- 53420 ms, beside 124966 ms for the plans
=== 27 passed, 0 failed ===
```

**build_1** (rc=1, 407 s)
```
  [FAIL] [W:geode] 4 seeds, 10 levels walk clean (styles { "hollow_stone": 9, "terraced": 1 }) -- seed 16838 tier 3 L0: ["HEADROOM_LOW:30<32@(34, 40, 369)"]
SUMMARY: 23/24 PASS, 1 FAIL
(tail)
  [PASS] [X:siege_tunnel] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 10656 ms (219118 cells) vs fast 1716 ms (219116 stands)
  [PASS] [W:smugglers_cove] 4 seeds, 10 levels walk clean (styles { "terraced": 9, "compound": 1 }) -- build mean 14515 ms max 19551, walk mean 3029 ms max 4280, 56.9 s wall
  [PASS] [O:smugglers_cove] every pack placed reachable in its room (or the nearest standable one), deterministic -- 93 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 1153 ms
  [PASS] [D:smugglers_cove] same plan same voxel_hash, next seed differs -- 2bbab7aaed52 / 66c7c73dc993
  [PASS] [X:smugglers_cove] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 10430 ms (204372 cells) vs fast 2062 ms (204363 stands)
levels built and walked: 60
time 380.2 s
SUMMARY: 23/24 PASS, 1 FAIL
```

**build_2** (rc=1, 396 s)
```
  [FAIL] [W:blight] 4 seeds, 10 levels walk clean (styles { "rootwork": 10 }) -- seed 24757 tier 4 L0: ["HEADROOM_LOW:28<32@(828, 44, 22)"]
  [FAIL] [W:dragon_roost] 4 seeds, 10 levels walk clean (styles { "den": 8, "organic": 2 }) -- seed 24757 tier 4 L2: ["HEADROOM_LOW:29<32@(403, 34, 52)"]
SUMMARY: 22/24 PASS, 2 FAIL
```

**build_3** (rc=0, 423 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_4** (rc=0, 742 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_5** (rc=1, 734 s)
```
  [FAIL] [W:lair] 4 seeds, 10 levels walk clean (styles { "den": 9, "drift": 1 }) -- seed 16838 tier 3 L2: ["HEADROOM_LOW:29<32@(384, 40, 246)"]
SUMMARY: 19/20 PASS, 1 FAIL
(tail)
  [PASS] [X:oubliette] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 10985 ms (205070 cells) vs fast 2582 ms (205067 stands)
  [PASS] [W:spire] 4 seeds, 30 levels walk clean (styles { "stack": 30 }) -- build mean 3050 ms max 8584, walk mean 1638 ms max 4963, 42.8 s wall
  [PASS] [O:spire] every pack placed reachable in its room (or the nearest standable one), deterministic -- 73 bodies, 0 spilled to a neighbouring room, 0 trimmed in tight rooms, occupants mean 809 ms
  [PASS] [D:spire] same plan same voxel_hash, next seed differs -- 96940b652a79 / 05291cf72646
  [PASS] [X:spire] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 5251 ms (126165 cells) vs fast 938 ms (126159 stands)
levels built and walked: 70
time 466.5 s
SUMMARY: 19/20 PASS, 1 FAIL
```

**test_barrow_ways_round** (rc=0, 289 s)
```
BARROW_WAYS_ROUND_SUMMARY: passed=3 failed=0
```

**test_db_bosses_unit** (rc=0, 54 s)
```
SUMMARY: 36/36 PASS, 0 FAIL
```

**test_db_judge** (rc=0, 164 s)
```
test_db_judge: 12 passed, 0 failed
```

**test_db_kinds** (rc=0, 465 s)
```
SUMMARY: 54/54 PASS, 0 FAIL
```

**test_db_loot_rules** (rc=0, 34 s)
```
SUMMARY: 17/17 PASS, 0 FAIL
```

**test_db_site_after** (rc=1, 53 s)
```
  [FAIL] A1 rules and theme lint clean; 27 of 27 kinds have their own table -- ["theme: kinds.geode.cleared -> resettled: who \'prospectors\' has no text"]
DB_SITE_AFTER_SUMMARY: passed=35 failed=1 total=36
(tail)
WARNING: ValleySession.load_valley: no ValleyDeeds
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] load_valley (res://scenes/valley/valley_session.gd:3485)
         [1] _session_part (res://world/dungeons/db/tests/test_db_site_after.gd:345)
         [2] _run (res://world/dungeons/db/tests/test_db_site_after.gd:249)
  [PASS] A10 the rows round-trip through the save file --  
DB_SITE_AFTER_SUMMARY: passed=35 failed=1 total=36
```

**test_dungeon_space** (rc=1, 2641 s)
```
  [FAIL] [S:blight] 9 levels, 63 fought rooms, all with room -- least clear: main 52, side 40, fight r 52, boss r 98; largest side 1204, build mean 15098 ms { "FIGHT_ROOM_TIGHT": 7 } ["s300:FIGHT_ROOM_TIGHT:L0R05:62<64", "s300:FIGHT_ROOM_TIGHT:L0R09:52<64", "s307:FIGHT_ROOM_TIGHT:L0R05:58<64", "s307:FIGHT_ROOM_TIGHT:L1R03:62<64", "s307:FIGHT_ROOM_TIGHT:L2R02:62<64", "s314:FIGHT_ROOM_TIGHT:L1R07:58<64"]
  [FAIL] [S:siege_tunnel] 9 levels, 59 fought rooms, all with room -- least clear: main 49, side 37, fight r 66, boss r 98; largest side 1204, build mean 7909 ms { "WAY_LOW": 9 } ["s300:WAY_LOW:L0E02:47<48@(463, 24, 366)", "s307:WAY_LOW:L2E00:47<48@(227, 24, 602)", "s307:WAY_LOW:L2E03:47<48@(517, 24, 144)", "s314:WAY_LOW:L0E02:47<48@(722, 24, 602)", "s314:WAY_LOW:L2E03:47<48@(446, 24, 366)", "s314:WAY_LOW:L3E00:47<48@(952, 24, 366)"]
SUMMARY: 30/32 PASS, 2 FAIL
```

**test_lord_halls** (rc=1, 679 s)
```
  [FAIL] LH1 :: 52 halls, 1 with something lower than the lord needs: blight 2
SUMMARY: 4 passed, 1 failed
(tail)
HALL vault_library 2: 0 of 28664 floor low, least 85 of 68 at (454, 109, 316) (hmoss), rim 98 middle 98, crumbs 0 {  }, drum 0.00
HALL vault_library 5: 0 of 28664 floor low, least 70 of 68 at (211, 94, 511) (hmoss), rim 82 middle 85, crumbs 0 {  }, drum 0.00
  [FAIL] LH1 :: 52 halls, 1 with something lower than the lord needs: blight 2
  [PASS] LH2 :: 12 caverns, 0 no higher in the middle: 
  [PASS] LH3 :: 0 caverns with rock loose in the air: 
  [PASS] LH4 :: 0 caverns with a wall like a drum: 
  [PASS] PLANTED :: a voxel hung in the hall is found in 13 of 13
SUMMARY: 4 passed, 1 failed
```

**test_room_blueprints** (rc=0, 370 s)
```
=== ROOM BLUEPRINTS: 211 passed, 0 failed (322973 ms) ===
```

**test_site_closed** (rc=0, 1698 s)
```
PASS lines: 3
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] CL1 17 levels of the hand-made places; open: 
  [PASS] CL2 116 levels of the kinds; open: 
  [PASS] CL3 planted: of a voxel out of the floor, one out of the roof beside a shaft and one above it 2 are found (2 wanted)
SUMMARY: 3/3 PASS, 0 FAIL
```

**test_site_content** (rc=0, 521 s)
```
SUMMARY test_site_content: 3 passed, 0 failed
29 rows
```

**test_site_dungeon_plan** (rc=0, 1422 s)
```
SUMMARY: 144/144 PASS, 0 FAIL
```

**test_site_kept** (rc=1, 3533 s)
```
  [FAIL] KE6 rev 2: 270 levels, 2 with a fault: cave 2 1 L1 ["HEADROOM_LOW:30<32@(490, 28, 575)"]; cave 3 1 L2 ["HEADROOM_LOW:28<32@(1000, 33, 872)"]
SUMMARY test_site_kept: 15 passed, 1 failed
(tail)
  [FAIL] KE6 rev 2: 270 levels, 2 with a fault: cave 2 1 L1 ["HEADROOM_LOW:30<32@(490, 28, 575)"]; cave 3 1 L2 ["HEADROOM_LOW:28<32@(1000, 33, 872)"]
  [PASS] KE3 rev 2: the mine is that of that playtest: true (today's would be another: true); the barrow never entered is today's: true
  [PASS] KE3 it mounts; 5 of 5 rooms stand where they stood; the walk finds []
  [PASS] KE3 lock lock0 is open, the chest of L0R03 empty, of the pack of 2 that fell nobody stands again (5 stand, 5 due); open: ["lock:lock0"]
  [PASS] KE4 the save has the plan (3282 letters), and it is the one he gets
  [PASS] KE5 the catacomb entered today is the same under another planner: true
  [PASS] KE7 a save of the 21st, of the 23rd, and one of the 21st saved again since are told apart
SUMMARY test_site_kept: 15 passed, 1 failed
```

**test_site_presets** (rc=1, 344 s)
```
  [FAIL] [P2b:tower_downward] room to fight, clear height, ways wide enough, after dressing -- ["L0 WAY_NARROW:L0E01:40<48@(256, 132, 214)"]
SUMMARY: 90/91 PASS, 1 FAIL, 307.7 s
(tail)
  [PASS] [F7] a puzzle that cannot be solved is caught
  [PASS] [F8] a hidden door with no clue is caught
  [PASS] [F9] one plan twice reads as alike
  [PASS] [F10] a mouth of the wrong kind or depth never takes it
  [PASS] [F13] two notes on one spot are caught
  [PASS] [F11] a secret nobody can find is caught by the play
  [PASS] [F12] a view walled up is caught
SUMMARY: 90/91 PASS, 1 FAIL, 307.7 s
```

**test_wide_bodies** (rc=1, 714 s)
```
  [FAIL] WB4 444 put in tight places, 1 stayed there ["smugglers_cove/s1/L1 L1R00 a boss of 1.13 m from (253, 24, 402), ends at (273, 24, 392)"]
SUMMARY: 5 passed, 1 failed
(tail)
levels 58, walks 66, longest graph 1853 ms, longest change of width 1.52 ms
  TOO TIGHT for its width, goes narrower: canyon_wyvern in ["dragon_roost/s1/L1 L1R03 (goes as one of 12 cells, wants 15)"]
  SQUEEZED ice_cavern/s1/L1 L1R00 ["a boss of 1.13 m"]: 1 of 160 steps
  [PASS] WB2 66 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 528 pushes against the walls, 0 ended too near []
  [FAIL] WB4 444 put in tight places, 1 stayed there ["smugglers_cove/s1/L1 L1R00 a boss of 1.13 m from (253, 24, 402), ends at (273, 24, 392)"]
  [PASS] WB5 498 bodies fielded, 18 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 5 passed, 1 failed
```

**Taken by GT8, 02:42 UTC: test_lord_halls, test_wide_bodies, test_site_dungeon_build, test_site_presets, test_site_dungeon_plan, test_site_content, test_site_puzzles, test_room_blueprints, test_site_kept, test_site_closed, test_barrow_ways_round, test_db_kinds, test_db_judge, test_db_bosses_unit, test_db_loot_rules, test_db_site_after, test_dungeon_space.** What is not named here is not mine.
test_site_dungeon_build runs in five parts by --kinds, all 27 kinds. test_site_puzzles runs with every other game on the box suspended.

**test_site_dungeon_build, one pattern so far: HEADROOM_LOW, one spot each, 28 to 30 where 32 are asked.** geode seed 16838 tier 3 level 0 at (34, 40, 369); blight seed 24757 tier 4 level 0 at (828, 44, 22); dragon_roost seed 24757 tier 4 level 2 at (403, 34, 52). The dragon roost was clean on claude/prod-cave-walls 0f9df624 (RES_1224_191029, the same seeds) and geode and blight on claude/prod-geode-blight a30b3cc9 (GT7). What lies between is the join and e523e50c, which breaks "the rock under the dome" at every height: a guess, not traced, that the broken rock hangs into the way.

All five build parts are in: a fourth kind has it too, lair seed 16838 tier 3 level 2 at (384, 40, 246), 29 of 32. **beast_nest is mended** (seed 8919, the stair out of reach). The other 23 kinds walk clean.

**test_site_puzzles is green, alone:** T1 counts the riddles by themselves now, 53420 ms of 90 s; the plans take 124966 ms beside that (16029 ms on claude/prod-words-whole 5f76546d, also alone). If that is not meant, the planning has become about eight times as slow on this tree.

**test_lord_halls LH1:** of 52 halls one has something lower than its lord needs, blight 2. It fits the headroom found in the build.

**test_db_site_after A1 is still the old gap:** kinds.geode.cleared -> resettled: who `prospectors` has no text (RES_1224_201330). **test_site_presets P2b tower_downward** is the known one, 40 of 48. **test_site_content is green for the first time** (SC1, SC2).

**test_wide_bodies WB4: the ice cavern is mended, one boss is stuck in another place now:** smugglers_cove seed 1 level 1, room L1R00, 1.13 m wide, put at (253, 24, 402), ends at (273, 24, 392); 443 of 444 get free.

**test_dungeon_space:** S:siege_tunnel is old (ways 47 high of 48, red on earlier trees too). **S:blight is new here:** seven fought rooms are too tight, 52 to 62 of 64 (seeds 300, 307, 314); the blight again, as in the build and in the lords' halls. test_site_closed, test_db_kinds, test_site_dungeon_plan are green.

**test_site_kept KE6, 268 of 270 kept levels walk clean, two caves do not: HEADROOM_LOW once more,** "cave 2 1 L1" at (490, 28, 575) 30 of 32, "cave 3 1 L2" at (1000, 33, 872) 28 of 32. With geode, blight, dragon_roost and lair that makes five kinds. The suite was green on claude/prod-cave-walls 0f9df624.


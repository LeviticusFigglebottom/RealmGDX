# Result 1223_114207_dungeons (part, 6 to come, 01:47 UTC, by GT8); open parts not begun by GT8 at 19:09 UTC on 24 Dec: free for whoever is idle
- branch: claude/prod-moments-one@7ebcd06d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| build_0 | 0 | 486 | 0 | 0 |
| build_1 | 0 | 585 | 0 | 0 |
| build_2 | 0 | 536 | 0 | 0 |
| build_3 | 0 | 322 | 0 | 0 |
| build_4 | 0 | 375 | 0 | 0 |

**build_0** (rc=0, 486 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_1** (rc=0, 585 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_2** (rc=0, 536 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_3** (rc=0, 322 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_4** (rc=0, 375 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```


## The rows of the session before (23 December)

- branch: claude/prod-moments-one@96cb3763; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| again_mine | 1 | 180 | 0 | 0 |
| again_siege_tunnel | 1 | 190 | 0 | 0 |
| crypt_plant_stiff | 1 | 194 | 0 | 0 |
| cult_shrine_plant_deaf | 1 | 197 | 0 | 0 |
| data_tools | 1 | 1360 | 0 | 0 |
| haunted_manor_plant_deaf | 1 | 189 | 0 | 0 |
| mine_plant_forget | 1 | 174 | 0 | 0 |
| mine_plant_harsh | 1 | 173 | 0 | 0 |
| mine_plant_walled | 1 | 175 | 0 | 0 |
| moments_barrow | 0 | 178 | 0 | 0 |
| moments_crypt | 0 | 165 | 0 | 0 |
| moments_cult_shrine | 0 | 138 | 0 | 0 |
| moments_delve_hold | 0 | 110 | 0 | 0 |
| moments_fey_hollow | 0 | 149 | 0 | 0 |
| moments_haunted_manor | 0 | 133 | 0 | 0 |
| moments_insect_hive | 0 | 150 | 0 | 0 |
| moments_lair | 0 | 156 | 0 | 0 |
| moments_mine | 1 | 180 | 0 | 0 |
| moments_siege_tunnel | 1 | 169 | 0 | 0 |
| moments_smugglers_cove | 0 | 209 | 0 | 0 |
| moments_vault_library | 0 | 130 | 0 | 0 |
| play_2seeds_a | 0 | 542 | 0 | 0 |
| test_barrow_halls | 0 | 386 | 0 | 0 |
| test_db_site_after | 0 | 39 | 0 | 0 |
| test_save_memory | 0 | 208 | 0 | 1 |
| test_save_released_formats | 0 | 43 | 0 | 0 |
| test_site_dungeon_plan | 0 | 178 | 0 | 0 |
| test_site_puzzles | 0 | 105 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 207 | 0 | 3 |

**again_mine** (rc=1, 180 s)
```
  [FAIL] MO4 a second player from within: "[@interact] Make it safe", 0 pulls, open false, written ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
(tail)
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]; way 0 of 2, in it ''
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [FAIL] MO4 a second player from within: "[@interact] Make it safe", 0 pulls, open false, written ["begun:0"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

**again_siege_tunnel** (rc=1, 190 s)
```
  [FAIL] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
(tail)
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:1"]; way 1 of 2, in it ''
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 1 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Dig through the fall", 4 pulls, open true, written ["begun:1", "dug"]
  [PASS] MO4 a second player from within: "[E] Dig through the fall", 4 pulls, open true, written ["begun:1", "dug"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [FAIL] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

**crypt_plant_stiff** (rc=1, 194 s)
```
  [FAIL] MO10 10 heads; off him by 0.73 and, when he has moved, 0.82; at the end off the door by 1.99
SUMMARY test_site_moments: 3 passed, 1 failed
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 17 kinds with a stage []
  [PASS] MO2 crypt: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO10 10 heads; off him by 0.73 and, when he has moved, 0.82; at the end off the door by 1.99
  [PASS] MO10 loaded again they still look at the door (0.00)
SUMMARY test_site_moments: 3 passed, 1 failed
```

**cult_shrine_plant_deaf** (rc=1, 197 s)
```
  [FAIL] MO11 cult_shrine: 1 in the room and 4 near; 0 called, 0 of them came nearer; 0 boards over: true; 0 stood in them
SUMMARY test_site_moments: 3 passed, 1 failed
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 17 kinds with a stage []
  [PASS] MO2 cult_shrine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO11 cult_shrine: 1 in the room and 4 near; 0 called, 0 of them came nearer; 0 boards over: true; 0 stood in them
  [PASS] MO11 cult_shrine: loaded again it does not begin a second time
SUMMARY test_site_moments: 3 passed, 1 failed
```

**data_tools** (rc=1, 1360 s)
```
15 passed in 1.11s
28 passed in 0.73s
321 passed in 2.35s
39 passed in 0.58s
19 passed in 0.75s
25 passed in 0.20s
21 passed in 0.22s
3 passed in 0.06s
1 failed, 47 passed, 1 skipped in 8.50s
-- FAIL: save_audit tests (9 s)
-- FAIL: save_audit mapping (--check docs/SAVES.md) (8 s)
17 passed in 0.13s
23 passed, 1 skipped in 4.02s
1 failed, 49 passed in 24.61s
-- FAIL: input_lint tests (25 s)
18 passed in 0.27s
19 passed in 0.17s
20 passed in 0.55s
10 passed in 0.11s
30 passed in 121.82s (0:02:01)
11 passed in 0.77s
19 passed in 0.09s
5 passed in 0.06s
14 passed in 0.41s
18 passed in 128.28s (0:02:08)
22 passed in 0.36s
27 passed in 11.96s
15 passed in 0.27s
14 passed in 0.87s
14 passed in 1.31s
12 passed in 10.57s
407 passed in 59.56s
-- FAIL: key_text_lint check (no key name in a player sentence: [@action]) (6 s)
11 passed in 0.07s
1 failed, 13 passed in 24.37s
-- FAIL: determinism_lint tests (24 s)
-- FAIL: raw_rng_lint check (21 s)
11 passed in 0.09s
24 passed in 20.09s
-- FAIL: voice_lint check (VOICE.md 7: no new findings per file) (11 s)
78 passed in 21.44s
54 passed in 4.84s
31 passed in 5.53s
16 passed in 2.91s
128 passed in 1.37s
176 passed in 272.55s (0:04:32)
8 passed in 0.15s
3 passed in 0.03s
11 passed in 2.71s
5 passed in 0.38s
== summary (92/99 passed, 1359 s, reports in /tmp/data_tools_ci.wlttZC)
```

**haunted_manor_plant_deaf** (rc=1, 189 s)
```
  [FAIL] MO9 15 of 15 fires out, the farthest after 3.6 s, the nearest after 3.9 s; 0 of 2 near ones come; ["warn", "dark", "over"]
SUMMARY test_site_moments: 3 passed, 1 failed
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 17 kinds with a stage []
  [PASS] MO2 haunted_manor: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO9 15 of 15 fires out, the farthest after 3.6 s, the nearest after 3.9 s; 0 of 2 near ones come; ["warn", "dark", "over"]
  [PASS] MO9 "The wicks take. The room is only a room."; after a load 4 of 15 burn, 3 places left to light; all within reach: true
SUMMARY test_site_moments: 3 passed, 1 failed
```

**mine_plant_forget** (rc=1, 174 s)
```
  [FAIL] MO7 loaded after the fall: the heap lies in way -1 (false), it can be dug
  [FAIL] MO4 a second player from within: "", 0 pulls, open true, written []
SUMMARY test_site_moments: 8 passed, 2 failed
```

**mine_plant_harsh** (rc=1, 173 s)
```
  [FAIL] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: true); then it falls (true), passable false, written ["begun:0"]; way 0 of 2, in it ''
  [FAIL] MO4 a second player from within: "[@interact] Make it safe", 0 pulls, open false, written ["begun:0"]
SUMMARY test_site_moments: 8 passed, 2 failed
```

**mine_plant_walled** (rc=1, 175 s)
```
  [FAIL] MO4 from the outside: "[E] Pull the stones away", 9 pulls, open false, written ["begun:0"]
  [FAIL] MO4 a second player from within: "[@interact] Make it safe", 0 pulls, open false, written ["begun:0"]
  [FAIL] MO4 loaded again it is still open, and there is nothing to dig
SUMMARY test_site_moments: 7 passed, 3 failed
```

**moments_barrow** (rc=0, 178 s)
```
SUMMARY test_site_moments: 5 passed, 0 failed
```

**moments_crypt** (rc=0, 165 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**moments_cult_shrine** (rc=0, 138 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**moments_delve_hold** (rc=0, 110 s)
```
SUMMARY test_site_moments: 3 passed, 0 failed
```

**moments_fey_hollow** (rc=0, 149 s)
```
SUMMARY test_site_moments: 3 passed, 0 failed
```

**moments_haunted_manor** (rc=0, 133 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**moments_insect_hive** (rc=0, 150 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**moments_lair** (rc=0, 156 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**moments_mine** (rc=1, 180 s)
```
  [FAIL] MO4 a second player from within: "[@interact] Make it safe", 0 pulls, open false, written ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
(tail)
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]; way 0 of 2, in it ''
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [FAIL] MO4 a second player from within: "[@interact] Make it safe", 0 pulls, open false, written ["begun:0"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

**moments_siege_tunnel** (rc=1, 169 s)
```
  [FAIL] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
(tail)
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:1"]; way 1 of 2, in it ''
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 1 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Dig through the fall", 4 pulls, open true, written ["begun:1", "dug"]
  [PASS] MO4 a second player from within: "[E] Dig through the fall", 4 pulls, open true, written ["begun:1", "dug"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [FAIL] MO8 begun by the second player: it falls here too, and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

**moments_smugglers_cove** (rc=0, 209 s)
```
SUMMARY test_site_moments: 4 passed, 0 failed
```

**moments_vault_library** (rc=0, 130 s)
```
SUMMARY test_site_moments: 3 passed, 0 failed
```

**play_2seeds_a** (rc=0, 542 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_barrow_halls** (rc=0, 386 s)
```
SUMMARY: 11/11 PASS, 0 FAIL
```

**test_db_site_after** (rc=0, 39 s)
```
DB_SITE_AFTER_SUMMARY: passed=36 failed=0 total=36
```

**test_save_memory** (rc=0, 208 s)
```
```

**test_save_released_formats** (rc=0, 43 s)
```
RELEASED_SAVE_FORMATS_SUMMARY: passed=50 failed=0
```

**test_site_dungeon_plan** (rc=0, 178 s)
```
SUMMARY: 109/109 PASS, 0 FAIL
```

**test_site_puzzles** (rc=0, 105 s)
```
=== 23 passed, 0 failed ===
```

**test_valley_site_dungeon_mount** (rc=0, 207 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

Kept short as in 1223_113102: dungeon_play with `--seeds 2`, build and entrance in parts at their own seeds. "The site save suites": no suite of that name exists; test_save_released_formats and test_save_memory run in their place.

**The two reds of the first part**, read from the code; both run a second time (again_*; mine MO4 is red again, the same line; siege_tunnel MO8 likewise):
- mine MO4, new since 92923f95 (10 of 10 there): from within, the nearest use is a trap ("Make it safe") and never "m|dig", in any of the eight steps along the heap, so there are no pulls. The 1.5 m given to `dig` in nearest_use does not outweigh that trap here.
- siege_tunnel MO8: the written tags are right (["begun:0"]), so the other half of the check is false: way 0 did not fall within the test's 3.0 s after the second player began it. The mine passes the same check.

**First part done: 10 of the 12 kinds green;** red are mine (MO4) and siege_tunnel (MO8), as above. smugglers_cove, red for MO7 earlier, is green. Plant harsh: MO3 red as asked (its MO4 is the red that stands without a plant too).
Plants so far: forget MO7 red, walled MO4 red, stiff MO10 red, as asked.
Plant deaf on haunted_manor: MO9 red; its MO11 half runs on cult_shrine.
Plant deaf on cult_shrine: MO11 red. All five plants are caught.

**The THEN part (plan, build, play, entrance, puzzles, barrow_halls, site_after, mount, saves, data_tools) runs on the newer 7ebcd06d** of the same branch, which came while it waited; op_lint of that commit stands in RES_1223_142639_dungeons. All rows named moments_, again_ or _plant_ are of 96cb3763.

**data_tools on 7ebcd06d: 92 of 99; seven gates, three causes, all this branch's:**
1. `[E]` written out in words for the player: site_stage.gd:423 and site_stage_rooms.gd:604 (key_text_lint, voice_lint, and with them input_lint tests). It wants `[@interact]`; a player who has moved the key reads the wrong one.
2. Two uses of the global random in site_stage.gd (raw_rng_lint and determinism_lint tests); it wants RealmRng:
```
272:			_dust(_way_at(way) + Vector3(randf_range(-0.6, 0.6), 2.0, randf_range(-0.6, 0.6)), 10, 0.25)
317:		var a := rng.randf() * TAU
318:		var r := rng.randf_range(float(ring[0]), float(ring[1])) if i > 0 else 0.0     # the first where he stands now: he must step aside
```
3. docs/SAVES.md line 454: the scope of site_dungeon_save.gd is "shared" there and "mixed" in the registry (save_audit mapping and its tests).

Green on 7ebcd06d: test_site_dungeon_plan 109, test_site_puzzles, test_barrow_halls 11, test_db_site_after 36, test_valley_site_dungeon_mount 21, test_save_released_formats 50, test_save_memory, play_2seeds_a 15. build and entrance come after the playtest round (lead, 13:23 ET).



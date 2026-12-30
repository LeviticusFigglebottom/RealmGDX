# Result 1230_190235_dungeons-walk_gt5 (final, 20:36 UTC, by GT5; 5 of 5)
- taken by GT5, 2026-12-30 19:05 UTC
- **ON 373f2e84, --whole: THE BARROW IS PLAYED FROM DOOR TO DOOR BY THE KEYS.** The New Journey of seed 1 has it at site_11 (PLAY_MOUTHS). Marta tells of it, he walks 1,560 m by the roads, goes down, solves the three riddles pz0 to pz2 (bearers_fires), fights 9 times, kills Hrodgar Under-Lord (38 hits, 414 of 410) and is out again: ended 'cleared', boss_slain true, 0 falls, 0 SCRIPT ERROR, 4.8 minutes below, 266 swings or so. His health was given back all the while, so this says the WAY is whole, not that the fight is fair. All lines are below. The run with the fight for real follows. (What stands under this is about e92107fb.)
- **NEITHER WALK BEGAN: 'PLAY_FAIL no mouth'. The tool is right: in the New Journey of seed 1, the one it always plays, no composed place stands anywhere: no barrow, no mine, no cove.** Cause found (this replaces my first note, which called the crypts free places for it; they are not):
  - SiteMade.choose works as written, but this country offers no mouth of the right kind. Its 12: blight_heart (2), crypt (2), sacrificial_altar, haunted_manor, abandoned_mine, sinkhole, ice_cave, sunken_temple, cave_mouth, ruined_tower. A barrow is only reached from barrow, kurgan, giant_grave, mammoth_graveyard, mausoleum_row or battlefield (kinds.json, poi_kind); a crypt leads to a crypt alone.
  - The mine: the one abandoned_mine is already 'last_shift' by hand. The cove: the sinkhole is 'widows_light' by hand, and the cave_mouth, which would do (chosen when I leave LordHalls out), has been given to the pillar_troll.
  - **Why test_site_made does not see it:** it plans with make_plan(s, [], 0, {}), without settlements. The same seed 1 gets the barrow there. In a journey the Chronicle's towns go into the plan, and other places come out. 'The barrow stands in every one of twelve new worlds' therefore does not hold for journeys as they are played. How many seeds lack it I have not measured; seed 1 does.
  - For the walk: --seed= does not change the journey (SeedSpin is set to 1 in _new_journey); it only goes into the record put behind a mouth. It needs another journey seed, or the barrow a place in this one.
  - For the preview: whoever begins seed 1 will not meet the barrow.
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| run_db_play__place_bearers_fire_whole | **red** (exit 1) | 166 | 4.5 | 0 | 0 |
| run_db_play__place_bearers_fire | **red** (exit 1) | 151 | 4.5 | 0 | 0 |
| run_db_play (a copy that only prints why; my probe) | **red** (exit 1) | 161 | 4.5 | 0 | 0 |
| run_db_play__place_bearers_fire_whole_on_373f2e84 | exit 0 | 781 | 6.1 | 0 | 1 |
| run_db_play__place_bearers_fire_on_373f2e84 | exit 0 | 835 | 6.1 | 0 | 1 |







### run_db_play__place_bearers_fire_whole: 1 lines
```
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire_whole: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire: 1 lines
```
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_FAIL no mouth
```

### run_db_play (a copy that only prints why; my probe): 10 lines
```
PLAY_PROBE idea bearers_fire: { "group": "dead", "body": "barrow_wight", "frame": "shaft", "boss": "barrow_king", "faction": "restless_dead", "kind": "barrow", "culture": ["steppe_riders", 620], "lord": "bowls", "choice": "rest", "way_out": ["hoist", "[@interact] Climb out by the bearers\'
PLAY_PROBE idea undermining: { "group": "rock", "body": "cave_troll", "frame": "rift", "boss": "pillar_troll", "faction": "goblins", "kind": "mine", "culture": ["", 0], "lord": "pillars", "choice": "seal_it_in", "way_out": ["climb", "[@interact] Climb out over the fallen roof", "Daylight 
PLAY_PROBE idea pumps: { "group": "wet", "body": "smugglers", "frame": "window", "boss": "smuggler_queen", "faction": "smugglers", "kind": "smugglers_cove", "culture": ["", 210], "lord": "quays", "choice": "take_a_cut", "way_out": ["climb", "[@interact] Climb the keeper\'s ladder", 
PLAY_PROBE by hand { "site_6": "last_shift", "site_7": "widows_light" }
PLAY_PROBE home (0.0, 0.0), hamlets [{ "id": "hub", "kind": "hamlet", "hub": true, "settlement_id": 216172782113783842, "name": "Galormar", "synthetic": false, "pos": (0.0, 0.0), "radius_m": 54.0, "ground_y": 3.25, "biome": "temperate_meadow", "culture": "", "population": 4619, "tier": 3, "node": "hub" }, { "id": "hamlet_1", "kind": "hamlet", "hub": false, "settlement_id": 216172782113783834, "name": "Draunbrook", "synthetic": false, "pos": (280.0, -520.0), "radius_m": 57.0, "ground_y": 27.3125, "biome": "mixed_forest", "culture":
PLAY_PROBE pos types [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
PLAY_PROBE rec { &"format": "realm-site-dungeon-record", &"site_id": "site_2", &"seed": 352619592, &"poi": "crypt", &"origin_story": "crypt", &"kind": "", &"tier": 2, &"danger": -1.0, &"biome": "witchwood", &"family": "", &"culture_builder": "", &"culture_now": "", &"faction": "", &"era_layers": [], &"history": [], &"near": { &"settlement": "216172782113783817", &"settlement_id": 216172782113783817, &"name": "Fenothas", &"culture": "", &"tier": "3", &"reasons": [], "way_m": 349.0 }, &"history_source": "none", "fits": true }
PLAY_PROBE seed typed 11, session seed 1, plan seed 1
PLAY_PROBE after, no lords: ["", "", "", "", "", "", "", "", "", "made_pumps_1", "", ""]
PLAY_FAIL no mouth
```

### run_db_play (a copy that only prints why; my probe): failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
PLAY_PROBE idea bearers_fire: { "group": "dead", "body": "barrow_wight", "frame": "shaft", "boss": "barrow_king", "faction": "restless_dead", "kind": "barrow", "culture": ["steppe_riders", 620], "lord": "bowls", "choice": "rest", "way_out": ["hoist", "[@interact] Climb out by the bearers\'
PLAY_PROBE idea undermining: { "group": "rock", "body": "cave_troll", "frame": "rift", "boss": "pillar_troll", "faction": "goblins", "kind": "mine", "culture": ["", 0], "lord": "pillars", "choice": "seal_it_in", "way_out": ["climb", "[@interact] Climb out over the fallen roof", "Daylight 
PLAY_PROBE idea pumps: { "group": "wet", "body": "smugglers", "frame": "window", "boss": "smuggler_queen", "faction": "smugglers", "kind": "smugglers_cove", "culture": ["", 210], "lord": "quays", "choice": "take_a_cut", "way_out": ["climb", "[@interact] Climb the keeper\'s ladder", 
PLAY_PROBE by hand { "site_6": "last_shift", "site_7": "widows_light" }
PLAY_PROBE home (0.0, 0.0), hamlets [{ "id": "hub", "kind": "hamlet", "hub": true, "settlement_id": 216172782113783842, "name": "Galormar", "synthetic": false, "pos": (0.0, 0.0), "radius_m": 54.0, "ground_y": 3.25, "biome": "temperate_meadow", "culture": "", "population": 4619, "tier": 3, "node": "hub" }, { "id": "hamlet_1", "kind": "hamlet", "hub": false, "settlement_id": 216172782113783834, "nam
PLAY_PROBE pos types [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
PLAY_PROBE rec { &"format": "realm-site-dungeon-record", &"site_id": "site_2", &"seed": 352619592, &"poi": "crypt", &"origin_story": "crypt", &"kind": "", &"tier": 2, &"danger": -1.0, &"biome": "witchwood", &"family": "", &"culture_builder": "", &"culture_now": "", &"faction": "", &"era_layers": [], &"history": [], &"near": { &"settlement": "216172782113783817", &"settlement_id": 21617278211378381
PLAY_PROBE seed typed 11, session seed 1, plan seed 1
PLAY_PROBE after, no lords: ["", "", "", "", "", "", "", "", "", "made_pumps_1", "", ""]
PLAY_FAIL no mouth
```

### run_db_play__place_bearers_fire_whole_on_373f2e84: 43 lines
```
PLAY_MOUTHS after 0 s: ["site_1 ", "site_2 ", "site_3 ", "site_4 ", "site_5 ", "site_6 ", "site_7 ", "site_8 ", "site_9 ", "site_10 ", "site_11 made_bearers_fire_1", "site_12 "]
PLAY_TOLD ["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"]
PLAY_ROAD { &"points": 411, &"metres": 1560, &"how": { "keys+step": 1, "keys": 136 }, &"left_m": 7, &"minutes": 219 }
PLAY_AT 0.3 min (445 s of real time, frame 10 ms, physics 4 ms) level 0, , health 100, swings 13, falls 0
PLAY_RIDDLE pz0 bearers_fires solved true
PLAY_AT 0.5 min (461 s of real time, frame 7 ms, physics 5 ms) level 0, L0R03, health 100, swings 13, falls 0
PLAY_SWING 25 at Skeleton 1.46 m (-0.01 up), health 10 of 64, state recover, he: busy true, wind 28, in water false; landed { "Skeleton": [7, 126.5] }
PLAY_AT 0.7 min (465 s of real time, frame 8 ms, physics 13 ms) level 0, L0R04, health 100, swings 33, falls 0
PLAY_SWING 50 at Mummy 1.45 m (-0.01 up), health 57 of 72, state recover, he: busy true, wind 11, in water false; landed { "Skeleton": [12, 211.6], "Mummy": [1, 15.0] }
PLAY_AT 0.8 min (468 s of real time, frame 11 ms, physics 12 ms) level 0, L0R04, health 100, swings 56, falls 0
PLAY_AT 1.0 min (475 s of real time, frame 9 ms, physics 5 ms) level 0, , health 100, swings 64, falls 0
PLAY_SWING 75 at Skeleton 1.52 m (-0.01 up), health 12 of 64, state recover, he: busy true, wind 77, in water false; landed { "Skeleton": [17, 303.9], "Mummy": [5, 79.1] }
PLAY_AT 1.2 min (481 s of real time, frame 9 ms, physics 13 ms) level 0, , health 100, swings 75, falls 0
PLAY_AT 1.3 min (487 s of real time, frame 18 ms, physics 6 ms) level 0, L0R05, health 100, swings 77, falls 0
PLAY_RIDDLE pz1 bearers_fires solved true
PLAY_AT 1.5 min (515 s of real time, frame 2983 ms, physics 12 ms) level 0, L0R05, health 100, swings 77, falls 0
PLAY_AT 1.7 min (522 s of real time, frame 8 ms, physics 7 ms) level 0, L0R02, health 100, swings 77, falls 0
PLAY_AT 1.8 min (532 s of real time, frame 10 ms, physics 7 ms) level 0, , health 100, swings 77, falls 0
PLAY_AT 2.0 min (542 s of real time, frame 2709 ms, physics 18 ms) level 0, L0R07, health 100, swings 77, falls 0
PLAY_AT 2.2 min (550 s of real time, frame 10 ms, physics 7 ms) level 0, L0R02, health 100, swings 77, falls 0
PLAY_AT 2.3 min (563 s of real time, frame 15 ms, physics 6 ms) level 1, L1R01, health 100, swings 77, falls 0
PLAY_AT 2.5 min (570 s of real time, frame 2583 ms, physics 51 ms) level 1, , health 100, swings 90, falls 0
PLAY_SWING 100 at Restless Ghost 1.30 m (-0.00 up), health 39 of 90, state recover, he: busy true, wind 55, in water false; landed { "Skeleton": [22, 395.4], "Mummy": [5, 79.1], "Restless Ghost": [4, 50.8] }
PLAY_AT 2.7 min (577 s of real time, frame 16 ms, physics 14 ms) level 1, L1R02, health 100, swings 100, falls 0
PLAY_AT 2.8 min (591 s of real time, frame 2400 ms, physics 5 ms) level 1, L1R02, health 100, swings 107, falls 0
PLAY_RIDDLE pz2 bearers_fires solved true
PLAY_AT 3.0 min (608 s of real time, frame 13 ms, physics 3 ms) level 1, L1R02, health 100, swings 111, falls 0
PLAY_AT 3.2 min (618 s of real time, frame 7 ms, physics 5 ms) level 1, L1R03, health 100, swings 111, falls 0
PLAY_AT 3.3 min (631 s of real time, frame 36 ms, physics 7 ms) level 1, L1R03, health 100, swings 111, falls 0
PLAY_AT 3.5 min (636 s of real time, frame 9 ms, physics 10 ms) level 1, , health 100, swings 111, falls 0
PLAY_AT 3.7 min (642 s of real time, frame 7 ms, physics 7 ms) level 1, L1R02, health 100, swings 119, falls 0
PLAY_SWING 125 at Hrodgar Under-Lord 1.24 m (-0.01 up), health 332 of 410, state recover, he: busy true, wind 60, in water false; landed { "Skeleton": [28, 504.4], "Mummy": [5, 79.1], "Restless Ghost": [8, 102.2], "Hrodgar Under-Lord": [3, 77.8] }
PLAY_SWING 150 at Hrodgar Under-Lord 1.80 m (-1.01 up), health 190 of 410, state recover, he: busy true, wind 30, in water false; landed { "Skeleton": [28, 504.4], "Mummy": [5, 79.1], "Restless Ghost": [8, 102.2], "Hrodgar Under-Lord": [11, 220.0] }
PLAY_AT 4.0 min (663 s of real time, frame 177 ms, physics 14 ms) level 1, , health 100, swings 168, falls 0
PLAY_SWING 175 at Hrodgar Under-Lord 1.58 m (-0.01 up), health 105 of 410, state recover, he: busy true, wind 20, in water false; landed { "Skeleton": [28, 504.4], "Mummy": [5, 79.1], "Restless Ghost": [8, 102.2], "Hrodgar Under-Lord": [17, 305.0] }
PLAY_AT 4.2 min (690 s of real time, frame 170 ms, physics 2 ms) level 1, L1R03, health 100, swings 194, falls 0
PLAY_SWING 200 at Hrodgar Under-Lord 1.59 m (-0.01 up), health 74 of 410, state recover, he: busy true, wind 7, in water false; landed { "Skeleton": [30, 542.2], "Mummy": [5, 79.1], "Restless Ghost": [8, 102.2], "Hrodgar Under-Lord": [23, 336.0] }
PLAY_AT 4.3 min (719 s of real time, frame 150 ms, physics 2 ms) level 1, L1R03, health 100, swings 217, falls 0
PLAY_SWING 225 at Hrodgar Under-Lord 1.30 m (-0.01 up), health 54 of 410, state recover, he: busy true, wind 1, in water false; landed { "Skeleton": [30, 542.2], "Mummy": [5, 79.1], "Restless Ghost": [8, 102.2], "Hrodgar Under-Lord": [27, 356.6] }
PLAY_AT 4.5 min (742 s of real time, frame 176 ms, physics 15 ms) level 1, L1R03, health 100, swings 246, falls 0
PLAY_SWING 250 at Hrodgar Under-Lord 1.51 m (-0.98 up), health 17 of 410, state recover, he: busy true, wind 0, in water false; landed { "Skeleton": [30, 542.2], "Mummy": [5, 79.1], "Restless Ghost": [8, 102.2], "Hrodgar Under-Lord": [34, 393.6] }
PLAY_AT 4.7 min (764 s of real time, frame 7 ms, physics 2 ms) level 1, L1R03, health 100, swings 266, falls 0
PLAY_ROW {"boss_slain":true,"drinks":0,"ended":"cleared","error_lines":[],"errors":0,"falls":0,"fights":9,"found":["You take A silver locket with a lock of hair, 7 coppers. Matron Edyth Barrow in Belorgard would want this back."],"guards":54,"hits":{"Hrodgar Under-Lord":[38,414.0],"Mummy":[5,79.1],"Restless Ghost":[8,102.2],"Skeleton":[30,542.2]},"jumped_over":3,"jumps":3,"killed_by":[],"kind":"crypt","levels":2,"lost_s":0.0,"minutes":4.8,"moment":"","mouth_out_prompt":"[@interact] Climb back up","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":1,"out_by_mouth":true,"out_of_reach":1,"out_s":12,"prompts":{"(none) reward":1,"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":2,"[@interact] Open it":1,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":136,"keys+step":1},"left_m":7,"metres":1560,"minutes":219,"points":411},"rooms":"13/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[37,16.2],"guard_break":[14,0.0],"hit":[5,49.3]},"style":"guard","swings":266,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":45,"told":["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"],"trophy":"[@interact] Take the oath-ring of Hrodgar Under-Lord","way_out":true,"way_out_prompt":"[@interact] Climb out by the bearers' ropes"}
```

### run_db_play__place_bearers_fire_on_373f2e84: 45 lines
```
PLAY_MOUTHS after 0 s: ["site_1 ", "site_2 ", "site_3 ", "site_4 ", "site_5 ", "site_6 ", "site_7 ", "site_8 ", "site_9 ", "site_10 ", "site_11 made_bearers_fire_1", "site_12 "]
PLAY_TOLD ["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"]
PLAY_ROAD { &"points": 411, &"metres": 1560, &"how": { "keys+step": 1, "keys": 136 }, &"left_m": 7, &"minutes": 219 }
PLAY_AT 0.3 min (470 s of real time, frame 8 ms, physics 5 ms) level 0, , health 99, swings 13, falls 0
PLAY_RIDDLE pz0 bearers_fires solved true
PLAY_AT 0.5 min (489 s of real time, frame 7 ms, physics 6 ms) level 0, L0R03, health 99, swings 13, falls 0
PLAY_SWING 25 at Skeleton 1.71 m (-0.01 up), health 64 of 64, state recover, he: busy true, wind 6, in water false; landed { "Skeleton": [9, 160.7] }
PLAY_AT 0.7 min (493 s of real time, frame 9 ms, physics 15 ms) level 0, L0R04, health 96, swings 33, falls 0
PLAY_SWING 50 at Mummy 1.47 m (-0.01 up), health 25 of 72, state recover, he: busy true, wind 25, in water false; landed { "Skeleton": [12, 215.2], "Mummy": [3, 46.7] }
PLAY_AT 0.8 min (502 s of real time, frame 2494 ms, physics 4 ms) level 0, L0R04, health 94, swings 54, falls 0
PLAY_AT 1.2 min (516 s of real time, frame 7 ms, physics 3 ms) level 0, , health 93, swings 71, falls 0
PLAY_SWING 75 at Skeleton 1.41 m (-0.01 up), health 15 of 64, state recover, he: busy true, wind 62, in water false; landed { "Skeleton": [17, 303.9], "Mummy": [5, 78.4] }
PLAY_AT 1.3 min (521 s of real time, frame 19 ms, physics 9 ms) level 0, , health 93, swings 75, falls 0
PLAY_AT 1.5 min (541 s of real time, frame 2492 ms, physics 2 ms) level 0, L0R05, health 93, swings 75, falls 0
PLAY_RIDDLE pz1 bearers_fires solved true
PLAY_AT 1.7 min (550 s of real time, frame 6 ms, physics 2 ms) level 0, , health 93, swings 75, falls 0
PLAY_AT 1.8 min (559 s of real time, frame 6 ms, physics 2 ms) level 0, L0R02, health 93, swings 75, falls 0
PLAY_AT 2.0 min (565 s of real time, frame 6 ms, physics 4 ms) level 0, L0R07, health 93, swings 75, falls 0
PLAY_AT 2.2 min (574 s of real time, frame 8 ms, physics 5 ms) level 0, , health 93, swings 75, falls 0
PLAY_AT 2.3 min (584 s of real time, frame 15 ms, physics 24 ms) level 1, L1R01, health 93, swings 75, falls 0
PLAY_AT 2.5 min (591 s of real time, frame 21 ms, physics 13 ms) level 1, L1R01, health 91, swings 88, falls 0
PLAY_AT 2.7 min (600 s of real time, frame 16 ms, physics 25 ms) level 1, L1R02, health 91, swings 93, falls 0
PLAY_SWING 100 at Restless Ghost 1.76 m (-0.01 up), health 24 of 90, state recover, he: busy false, wind 60, in water false; landed { "Skeleton": [22, 392.6], "Mummy": [5, 78.4], "Restless Ghost": [5, 65.9] }
PLAY_AT 2.8 min (615 s of real time, frame 5 ms, physics 2 ms) level 1, L1R02, health 73, swings 103, falls 0
PLAY_RIDDLE pz2 bearers_fires solved true
PLAY_AT 3.0 min (632 s of real time, frame 2751 ms, physics 7 ms) level 1, L1R02, health 72, swings 107, falls 0
PLAY_AT 3.2 min (641 s of real time, frame 3006 ms, physics 3 ms) level 1, L1R03, health 72, swings 107, falls 0
PLAY_AT 3.3 min (656 s of real time, frame 21 ms, physics 4 ms) level 1, L1R03, health 72, swings 107, falls 0
PLAY_AT 3.5 min (660 s of real time, frame 7 ms, physics 4 ms) level 1, L1R02, health 72, swings 107, falls 0
PLAY_AT 3.7 min (664 s of real time, frame 9 ms, physics 23 ms) level 1, L1R01, health 59, swings 115, falls 0
PLAY_SWING 125 at Skeleton 1.45 m (-0.01 up), health 26 of 64, state recover, he: busy true, wind 44, in water false; landed { "Skeleton": [30, 539.4], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [2, 52.8] }
PLAY_AT 3.8 min (671 s of real time, frame 9 ms, physics 16 ms) level 1, L1R01, health 48, swings 128, falls 0
PLAY_SWING 150 at Hrodgar Under-Lord 1.76 m (0.24 up), health 241 of 410, state recover, he: busy true, wind 2, in water false; landed { "Skeleton": [32, 573.6], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [8, 169.4] }
PLAY_AT 4.0 min (676 s of real time, frame 9 ms, physics 14 ms) level 1, L1R01, health 48, swings 158, falls 0
PLAY_SWING 175 at Hrodgar Under-Lord 1.77 m (0.01 up), health 134 of 410, state recover, he: busy true, wind 23, in water false; landed { "Skeleton": [32, 573.6], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [12, 276.2] }
PLAY_SWING 200 at Hrodgar Under-Lord 1.61 m (-0.01 up), health 108 of 410, state recover, he: busy true, wind 16, in water false; landed { "Skeleton": [34, 607.8], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [17, 302.4] }
PLAY_AT 4.3 min (736 s of real time, frame 234 ms, physics 30 ms) level 1, L1R01, health 45, swings 208, falls 0
PLAY_SWING 225 at Hrodgar Under-Lord 1.57 m (-0.01 up), health 81 of 410, state recover, he: busy true, wind 29, in water false; landed { "Skeleton": [36, 644.8], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [22, 328.8] }
PLAY_AT 4.5 min (768 s of real time, frame 164 ms, physics 14 ms) level 1, L1R01, health 43, swings 226, falls 0
PLAY_SWING 250 at Hrodgar Under-Lord 1.42 m (-0.21 up), health 50 of 410, state recover, he: busy true, wind 0, in water false; landed { "Skeleton": [36, 644.8], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [28, 360.0] }
PLAY_AT 4.7 min (790 s of real time, frame 150 ms, physics 3 ms) level 1, L1R01, health 42, swings 256, falls 0
PLAY_SWING 275 at Hrodgar Under-Lord 0.40 m (-0.01 up), health 25 of 410, state recover, he: busy true, wind 0, in water false; landed { "Skeleton": [36, 644.8], "Mummy": [5, 78.4], "Restless Ghost": [7, 90.3], "Hrodgar Under-Lord": [33, 385.4] }
PLAY_AT 4.8 min (812 s of real time, frame 2742 ms, physics 7 ms) level 1, L1R01, health 41, swings 284, falls 0
PLAY_AT 5.0 min (818 s of real time, frame 19 ms, physics 17 ms) level 1, L1R03, health 41, swings 284, falls 0
PLAY_ROW {"boss_slain":true,"drinks":0,"ended":"cleared","error_lines":[],"errors":0,"falls":0,"fights":11,"found":["You take A silver locket with a lock of hair, 7 coppers. Matron Edyth Barrow in Belorgard would want this back.","You take the oath-ring of Hrodgar Under-Lord. A twisted gold ring with a dark stone, too wide for any living hand. Men swore on it, and he held them to it after"],"guards":59,"hits":{"Hrodgar Under-Lord":[35,415.0],"Mummy":[5,78.4],"Restless Ghost":[7,90.3],"Skeleton":[36,644.8]},"jumped_over":2,"jumps":2,"killed_by":[],"kind":"crypt","levels":2,"lost_s":0.0,"minutes":5.1,"moment":"","mouth_out_prompt":"[@interact] Climb back up","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":1,"out_by_mouth":true,"out_of_reach":1,"out_s":19,"prompts":{"(none) reward":1,"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":2,"[@interact] Open it":1,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":136,"keys+step":1},"left_m":7,"metres":1560,"minutes":219,"points":411},"rooms":"13/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[45,19.5],"guard_break":[13,0.0],"hit":[4,40.3],"missed":[2,0.0]},"style":"guard","swings":284,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":47,"told":["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"],"trophy":"[@interact] Take the oath-ring of Hrodgar Under-Lord","way_out":true,"way_out_prompt":"[@interact] Climb out by the bearers' ropes"}
```

## Notes
- 887e42de00 gives the barrow a mouth in every new journey, seed 1 too, so both walks run again on 373f2e84 (the second preview's join).

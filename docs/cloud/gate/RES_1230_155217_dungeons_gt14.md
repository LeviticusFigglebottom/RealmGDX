# Result 1230_155217_dungeons_gt14 (part, 7 to come, 17:24 UTC, by GT14)
- branch: claude/prod-dungeons-r29 @ 6d233bf51; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 13 not**; SCRIPT ERROR lines: 35896; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_site_puzzles_by_hand (PH6, seed 6), test_site_puzzles_by_hand (PH6, seed 7), test_site_puzzles_by_hand (PH6, seed 8), test_site_puzzles_by_hand (PH6, seed 9), test_site_puzzles_by_hand (PH6, seed 10), test_site_puzzles_by_hand (PH6, seed 11), test_site_puzzles_by_hand (PH6, seed 12). What is not named is free.

test_site_puzzles_by_hand would take over five hours in one piece. It runs in parts, by its own switches: everything but PH6 (REALM_PZ_PURE=1), then PH6 place by place (REALM_PZ_QUICK=1 with REALM_PZ_ONLY=<name> or s<seed>_). **GT14 goes from seed 1 upwards; whoever is free takes seeds from 12 downwards: name them in your page and I drop them.**
<!-- -->
- **FOR DUNGEONS, in the game's own code: 35,896 SCRIPT ERRORs while the made places are built. One key is used for two things.** `site_dressing_rooms.gd:26` writes `rm["raised"] = raise_roof(b, rm)`, a yes or no; `SiteGreat._ground` (`site_great.gd:104`) takes `rm["raised"]` for a Dictionary of raised floor and stops there at every column ("could not convert value to 'Dictionary'"); `site_dungeon_builder.gd:1555` reads it as a Dictionary too (once: "Trying to assign value of type 'bool'"). So the raised floor is laid but never told, and the way goes on not knowing of it. In made_bearers_fire_1 (16,383), made_bearers_fire_2 (10,368) and made_undermining_2 (9,145); none in last_procession and made_undermining_1. Cure by reading, not tried: another name for one of the two, e.g. "roof_raised" in site_dressing_rooms.gd lines 26 and 33.
- `preset_check` ends with faults=4; its lines are whole below.
- `test_site_puzzles_by_hand`, everything but PH6: two reds. **PH1 s3_site_12 plate4 is the old one** (GT5, 25 December). **PH8, the new check, is red**, the same in every part: what the test calls hidden (pan, weight, tap, plug, gate) has no word at tap0, gate1, gate8, plug1, while basin0, basin1 and the scale, which it does not call hidden, have one ("Basin 1 stands at 0 hands."); and `s1_site_1 pz0 names []`: nothing there is named as untouched. Test and `state_word`/`untouched` do not agree on which is which. As PH8 is asked in every part, every part below is red by it; what counts there is its PH6 lines.

preset_check, all lines (the SCRIPT ERRORs left out):
```
== last_procession (seed 4242, mixed_forest): The Last Procession, 19 rooms, 2 levels, digest da150ebfd535
  plan: ok
  built in 10297 ms, the end seen from 0 places in the first room
  steps: 32 down, 53 wide, risers 4, 64 high over them, disc 98, 133697 stands (294 off the walked floor), 0 out of his reach
  walk: ["L1 DOOR_BLOCKED_W:L1E08:L1R07:1", "L1 DOOR_BLOCKED_H:L1E08:L1R07:18"]
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest a70744329703
  plan: ok
  built in 12488 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest cf16c7ea25b0
  plan: ok
  built in 14040 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
  view: ok
  play: ok
== made_undermining_1 (seed 4242, mixed_forest): The Hanging Bridges, 16 rooms, 2 levels, digest 11204502f670
  plan: ok
  built in 10305 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_undermining_2 (seed 4242, mixed_forest): The Hanging Bridges, 16 rooms, 2 levels, digest 2ee6091d4d02
  plan: ok
  built in 11137 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
  view: ok
  play: ok
PRESET CHECK faults=4
```
test_site_puzzles_by_hand, everything but PH6, all lines (cut at 700 letters):
```
  [PASS] PH0 150 places, 409 puzzles, 13 families -- { "sluice_pools": 32, "water_channels": 33, "history_seal": 31, "brazier_ring": 38, "bell_chime": 55, "star_dials": 44, "counterweight_scales": 20, "ancestor_bones": 25, "statue_push": 27, "many_way_lock": 33, "pressure_plates": 14, "mirror_beam": 39, "lever_bank": 18 }
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [PASS] PH2 409 old bolts give -- []
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [FAIL] PH8 13 things say how they stand where the eye cannot tell, 69 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
  [PASS] PH4 115 things of 13 families have words and a shape -- []
  [PASS] PH7 118 doors locked with a key say truly where it lies -- { "on this level": 107, "above": 11 } []
  [PASS] PH7 planted: "somewhere below" at every door, as it was, is wrong -- 118 of 118
  [PASS] PH7 6 locks: offered while shut, silent once open; 1 stairs back lead up and say so -- []
  [PASS] PH5 the key is for what he looks at (the bells, 119 places, 1 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 planted: with the elbow counting as before, another bell than the one he looks at rings -- 7 places
  [PASS] PH5 a blow rings the bell before him -- pz0/bell3 { &"v": [1], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a blow the other way rings nothing
  [PASS] PH5 a wrong bell begins the verse again and says so -- Emmon is called. 0 / 5 names are told in their order.
  [PASS] PH5 an arrow rings it too -- pz0/bell3
  [PASS] PH5 what the other did stands, also after the level was left -- { &"v": [2], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a save loaded in the middle has it as it was
  [PASS] PH5 the verse rung through solves it
  [PASS] PH4 planted: one bell without a prompt is found -- ["pz0/bell0"]
  [PASS] PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither -- s1_site_2
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s1_site_8 3,12;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
SUMMARY: 25/27 PASS, 2 FAIL
```
**PH6 lines so far**: 70 places played, 0 not to the end.
```
  [PASS] PH6 s1_site_1 blight: 2 puzzles, 10 rooms, 3 min -- []  (48790 ms)
  [PASS] PH6 s1_site_2 cult_shrine: 2 puzzles, 16 rooms, 4 min -- []  (55396 ms)
  [PASS] PH6 s1_site_3 crypt: 2 puzzles, 14 rooms, 5 min -- []  (38105 ms)
  [PASS] PH6 s1_site_4 haunted_manor: 2 puzzles, 10 rooms, 4 min -- []  (35102 ms)
  [PASS] PH6 s1_site_5 blight: 3 puzzles, 30 rooms, 9 min -- []  (123823 ms)
  [PASS] PH6 s1_site_6 delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (72111 ms)
  [PASS] PH6 s1_site_7 barrow: 4 puzzles, 23 rooms, 11 min -- []  (114634 ms)
  [PASS] PH6 s1_site_8 warren: 2 puzzles, 14 rooms, 4 min -- []  (48402 ms)
  [PASS] PH6 s1_site_9 sunken_temple: 3 puzzles, 27 rooms, 9 min -- []  (101666 ms)
  [PASS] PH6 s1_site_10 ice_cavern: 5 puzzles, 21 rooms, 10 min -- []  (107102 ms)
  [PASS] PH6 s1_site_11 flooded_depth: 4 puzzles, 23 rooms, 10 min -- []  (147590 ms)
  [PASS] PH6 s1_site_12 spire: 3 puzzles, 15 rooms, 7 min -- []  (78306 ms)
  [PASS] PH6 s2_site_1 crypt: 2 puzzles, 14 rooms, 5 min -- []  (38951 ms)
  [PASS] PH6 s2_site_2 barrow: 4 puzzles, 24 rooms, 9 min -- []  (105626 ms)
  [PASS] PH6 s2_site_3 lair: 5 puzzles, 13 rooms, 9 min -- []  (113047 ms)
  [PASS] PH6 s2_site_4 spire: 3 puzzles, 29 rooms, 10 min -- []  (79158 ms)
  [PASS] PH6 s2_site_5 mine: 2 puzzles, 13 rooms, 6 min -- []  (52580 ms)
  [PASS] PH6 s2_site_6 sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (122398 ms)
  [PASS] PH6 s2_site_7 blight: 2 puzzles, 13 rooms, 4 min -- []  (50681 ms)
  [PASS] PH6 s2_site_8 beast_nest: 2 puzzles, 8 rooms, 4 min -- []  (29861 ms)
  [PASS] PH6 s2_site_9 sunken_temple: 2 puzzles, 13 rooms, 4 min -- []  (44902 ms)
  [PASS] PH6 s2_site_10 crypt: 1 puzzles, 4 rooms, 1 min -- []  (8957 ms)
  [PASS] PH6 s2_site_11 haunted_manor: 2 puzzles, 9 rooms, 5 min -- []  (54570 ms)
  [PASS] PH6 s2_site_12 cult_shrine: 2 puzzles, 10 rooms, 3 min -- []  (34137 ms)
  [PASS] PH6 s3_site_1 barrow: 2 puzzles, 9 rooms, 3 min -- []  (41220 ms)
  [PASS] PH6 s3_site_2 mine: 3 puzzles, 13 rooms, 6 min -- []  (45449 ms)
  [PASS] PH6 s3_site_3 lair: 2 puzzles, 7 rooms, 2 min -- []  (27738 ms)
  [PASS] PH6 s3_site_4 fey_hollow: 2 puzzles, 7 rooms, 3 min -- []  (20554 ms)
  [PASS] PH6 s3_site_5 sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (112035 ms)
  [PASS] PH6 s3_site_6 spire: 4 puzzles, 24 rooms, 10 min -- []  (76861 ms)
  [PASS] PH6 s3_site_7 crypt: 4 puzzles, 27 rooms, 10 min -- []  (148340 ms)
  [PASS] PH6 s3_site_8 ice_cavern: 3 puzzles, 26 rooms, 9 min -- []  (145971 ms)
  [PASS] PH6 s3_site_9 warren: 3 puzzles, 21 rooms, 8 min -- []  (77874 ms)
  [PASS] PH6 s3_site_10 barrow: 3 puzzles, 14 rooms, 6 min -- []  (66241 ms)
  [PASS] PH6 s3_site_11 beast_nest: 5 puzzles, 15 rooms, 8 min -- []  (83663 ms)
  [PASS] PH6 s3_site_12 barrow: 2 puzzles, 12 rooms, 5 min -- []  (48652 ms)
  [PASS] PH6 s4_site_1 crypt: 3 puzzles, 14 rooms, 6 min -- []  (76800 ms)
  [PASS] PH6 s4_site_2 barrow: 3 puzzles, 17 rooms, 8 min -- []  (68953 ms)
  [PASS] PH6 s4_site_3 fey_hollow: 2 puzzles, 7 rooms, 3 min -- []  (20664 ms)
  [PASS] PH6 s4_site_4 cave: 2 puzzles, 13 rooms, 4 min -- []  (56602 ms)
  [PASS] PH6 s4_site_5 sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (123037 ms)
  [PASS] PH6 s4_site_6 sunken_temple: 3 puzzles, 29 rooms, 9 min -- []  (153128 ms)
  [PASS] PH6 s4_site_7 smugglers_cove: 2 puzzles, 14 rooms, 4 min -- []  (43653 ms)
  [PASS] PH6 s4_site_8 cult_shrine: 4 puzzles, 21 rooms, 9 min -- []  (88314 ms)
  [PASS] PH6 s4_site_9 delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (71094 ms)
  [PASS] PH6 s4_site_10 crypt: 2 puzzles, 14 rooms, 6 min -- []  (37059 ms)
  [PASS] PH6 s4_site_11 beast_nest: 1 puzzles, 3 rooms, 1 min -- []  (7719 ms)
  [PASS] PH6 s4_site_12 blight: 2 puzzles, 9 rooms, 4 min -- []  (40841 ms)
  [PASS] PH6 s5_site_1 geode: 4 puzzles, 19 rooms, 9 min -- []  (96095 ms)
  [PASS] PH6 s5_site_2 spire: 4 puzzles, 25 rooms, 10 min -- []  (100306 ms)
  [PASS] PH6 s5_site_3 geode: 2 puzzles, 9 rooms, 4 min -- []  (36352 ms)
  [PASS] PH6 s5_site_4 spire: 3 puzzles, 15 rooms, 6 min -- []  (60686 ms)
  [PASS] PH6 s5_site_5 barrow: 2 puzzles, 11 rooms, 4 min -- []  (50912 ms)
  [PASS] PH6 s5_site_6 spire: 3 puzzles, 29 rooms, 10 min -- []  (83643 ms)
  [PASS] PH6 s5_site_7 crypt: 2 puzzles, 14 rooms, 5 min -- []  (37361 ms)
  [PASS] PH6 s5_site_8 geode: 2 puzzles, 11 rooms, 4 min -- []  (84195 ms)
  [PASS] PH6 s5_site_9 catacomb: 2 puzzles, 10 rooms, 3 min -- []  (42099 ms)
  [PASS] PH6 s5_site_10 mine: 2 puzzles, 13 rooms, 5 min -- []  (43294 ms)
  [PASS] PH6 s5_site_11 haunted_manor: 2 puzzles, 9 rooms, 4 min -- []  (47428 ms)
  [PASS] PH6 s5_site_12 crypt: 2 puzzles, 12 rooms, 5 min -- []  (46626 ms)
  [PASS] PH6 s6_site_1 barrow: 2 puzzles, 13 rooms, 4 min -- []  (53846 ms)
  [PASS] PH6 s6_site_2 crypt: 2 puzzles, 14 rooms, 5 min -- []  (37587 ms)
  [PASS] PH6 s6_site_3 barrow: 3 puzzles, 13 rooms, 6 min -- []  (64146 ms)
  [PASS] PH6 s6_site_4 smugglers_cove: 2 puzzles, 14 rooms, 4 min -- []  (41524 ms)
  [PASS] PH6 last_shift delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (79491 ms)
  [PASS] PH6 widows_light smugglers_cove: 2 puzzles, 14 rooms, 5 min -- []  (52696 ms)
  [PASS] PH6 drowned_choir sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (145519 ms)
  [PASS] PH6 tower_downward spire: 3 puzzles, 29 rooms, 9 min -- []  (110303 ms)
  [PASS] PH6 borrowed_supper fey_hollow: 2 puzzles, 7 rooms, 4 min -- []  (21513 ms)
  [PASS] PH6 house_that_counts crypt: 2 puzzles, 14 rooms, 5 min -- []  (41053 ms)
```

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_site_puzzles | 6d233bf5 | pass | 0 | 296 | 3344 | 0 | 0 | 1 |
| test_torch_at_brazier | 6d233bf5 | pass | 0 | 184 | 4710 | 0 | 0 | 1 |
| world/dungeons/tools/preset_check.gd (the tool asked for besides) | 6d233bf5 | **red** | 1 | 277 | 3853 | 35896 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, borrowed_supper) | 6d233bf5 | **red** | 1 | 415 | 4169 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (all but PH6) | 6d233bf5 | **red** | 1 | 882 | 4089 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, drowned_choir) | 6d233bf5 | **red** | 1 | 525 | 4308 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, house_that_counts) | 6d233bf5 | **red** | 1 | 442 | 4096 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, last_shift) | 6d233bf5 | **red** | 1 | 454 | 4154 | 0 | 0 | 1 |
| test_site_puzzles_by_hand (PH6, tower_downward) | 6d233bf5 | **red** | 1 | 521 | 4180 | 0 | 0 | 1 |
| test_site_puzzles_by_hand (PH6, widows_light) | 6d233bf5 | **red** | 1 | 531 | 4082 | 0 | 0 | 1 |
| test_site_puzzles_by_hand (PH6, seed 1) | 6d233bf5 | **red** | 1 | 1428 | 4512 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 2) | 6d233bf5 | **red** | 1 | 1186 | 4383 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 3) | 6d233bf5 | **red** | 1 | 1334 | 4343 | 0 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, seed 4) | 6d233bf5 | **red** | 1 | 1194 | 4367 | 0 | 0 | 1 |
| test_site_puzzles_by_hand (PH6, seed 5) | 6d233bf5 | **red** | 1 | 1137 | 4259 | 0 | 0 | 1 |

world/dungeons/tools/preset_check.gd the tool asked for besides (6d233bf5):
```
no FAIL line; last lines:
built in 11137 ms, the end seen from 0 places in the first room
walk: ok
shortcut: ok
space: ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
view: ok
play: ok
PRESET CHECK faults=4
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
at: _ground (res://world/dungeons/site/site_great.gd:104)
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
at: _ground (res://world/dungeons/site/site_great.gd:104)
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
at: _ground (res://world/dungeons/site/site_great.gd:104)
```

test_site_puzzles_by_hand PH6, borrowed_supper (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/26 PASS, 1 FAIL
```

test_site_puzzles_by_hand all but PH6 (6d233bf5):
```
[FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 69 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/27 PASS, 2 FAIL
```

test_site_puzzles_by_hand PH6, drowned_choir (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/26 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, house_that_counts (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/26 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, last_shift (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/26 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, tower_downward (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/26 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, widows_light (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 67 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 27/28 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, seed 1 (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 36/37 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, seed 2 (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 69 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 38/39 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, seed 3 (6d233bf5):
```
[FAIL] PH1 1761 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 66 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 37/39 PASS, 2 FAIL
```

test_site_puzzles_by_hand PH6, seed 4 (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 67 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 38/39 PASS, 1 FAIL
```

test_site_puzzles_by_hand PH6, seed 5 (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 67 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 38/39 PASS, 1 FAIL
```

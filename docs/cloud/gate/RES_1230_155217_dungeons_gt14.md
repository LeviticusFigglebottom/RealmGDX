# Result 1230_155217_dungeons_gt14 (part, 12 to come, 16:35 UTC, by GT14)
- branch: claude/prod-dungeons-r29 @ 6d233bf51; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 8 not**; SCRIPT ERROR lines: 35896; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_site_puzzles_by_hand (PH6, seed 1), test_site_puzzles_by_hand (PH6, seed 2), test_site_puzzles_by_hand (PH6, seed 3), test_site_puzzles_by_hand (PH6, seed 4), test_site_puzzles_by_hand (PH6, seed 5), test_site_puzzles_by_hand (PH6, seed 6), test_site_puzzles_by_hand (PH6, seed 7), test_site_puzzles_by_hand (PH6, seed 8), test_site_puzzles_by_hand (PH6, seed 9), test_site_puzzles_by_hand (PH6, seed 10), test_site_puzzles_by_hand (PH6, seed 11), test_site_puzzles_by_hand (PH6, seed 12). What is not named is free.
Running now: test_site_puzzles_by_hand, test_site_puzzles_by_hand, test_site_puzzles_by_hand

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

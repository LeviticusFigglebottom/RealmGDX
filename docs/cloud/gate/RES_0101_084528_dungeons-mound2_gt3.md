# Result 0101_084528_dungeons-mound2_gt3 (FINAL, 10:12 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 7b42c9286; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3 has the whole of this list, on 7b42c92862, one suite at a time. FINAL: every suite has run.** What has ended stands in the table.

**test_site_ways_out:** after the SCRIPT ERROR at test_site_ways_out.gd:92 (a Nil where a Dictionary is wanted) nothing more came for four minutes; GT3 stopped it, its exit code is GT3's. WY1 and WY2 stood by then.

**test_boss_signs: red (exit 1).** Every failing line, whole:
```
CHECK FAIL BS1 three words or fewer for every stroke [["last_procession (hall)", "past_the_bier", 0, "Out of its way!", 1.18125, true, "Out of its way!"], ["last_procession (hall)", "past_the_bier", 1, "Out of its way!", 1.125, true, "Out of its way!"], ["last_procession (hall)", "along_the_floor", 2, "Out of its way!", 1.06875, true, "Out of its way!"], ["house_founder", "toll", 0, "On the fifth toll!", 2.4, false, "On the fifth toll!"], ["house_founder", "toll", 1, "On the fifth toll!", 2.4, false, "On the fifth toll!"]]
TEST boss_signs FAIL (15 checks, 1 failed)
```

**test_db_lord_sheets: red (exit 1).** Every failing line, whole:
```
[FAIL] GP1 planted: a blow on her cloth is a blow like any, and LG3 is red
SUMMARY: 6 PASS, 1 FAIL
```

**test_db_lord_why: red (exit 1).** Every failing line, whole:
```
[FAIL] LW1 grey_lady, from_the_sheet: the grit runs 0.0 m out, he was found at 2.1 m -- { &"came": true, &"rim": false, &"far": 0.0, &"stood": 2.11457705497742, &"fell": true, &"why": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer. No guard will hold that. Get clear. Her wreath lies on hers. Strike that one before it stands up; or be two steps away when it does.", &"tell": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer.", &"stroke": "from_the_sheet", &"broke": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer. No guard will hold that. Get clear. Her wreath lies on hers. Strike that one before it stands up; or be two steps away when it does.", &"late": "" }
[FAIL] LW1 smuggler_queen, : the grit runs 0.0 m out, he was found at 0.0 m -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "" }
[FAIL] LW2 smuggler_queen:  -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "" }
[FAIL] LP1 smuggler_queen, planted: no grit is seen
SUMMARY: 16 PASS, 4 FAIL
```

**test_first_looks: red (exit 1).** Every failing line, whole:
```
FAIL FL1: 233 files draw: 29 on the list, 192 in the account; nobody knows of: ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_barrow_refuge.gd", "res://world/dungeons/db/db_lord_thing.gd", "res://world/dungeons/db/howe_keeper.gd", "res://world/dungeons/db/lord_bowls.gd", "res://world/dungeons/db/lord_pieces.gd", "res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/db/lord_ship.gd", "res://world/dungeons/db/lord_tide.gd", "res://world/dungeons/db/site_hung_load.gd", "res://world/dungeons/site/site_late_ways.gd", "res://world/dungeons/site/site_movers.gd"]
FIRST LOOKS 1 FAILED
```

**test_mouth_walks: red (exit 1).** Every failing line, whole:
```
[FAIL] MW1 233 mouths of 6 countries, a step over 0.5 m on the way in: 23 ["seed 1 mine_adit/hold/1/highland/clanfolk/v6 (268, -1564): 0.69 m, 9.2 m before it", "seed 1 mine_adit/delve/3/arcane/hearthfolk/v6 (-2662, 2326): 0.56 m, 9.7 m before it", "seed 1 manor_steps/hold/2/temperate/imperial/v6 (-1608, 1656): 0.57 m, 6.3 m before it", "seed 2 warren_hole/delve/3/highland//v6 (294, -3652): 0.85 m, 5.7 m before it", "seed 2 mine_adit/hold/2/highland/hearthfolk/v6 (-1256, -2211): 0.92 m, 8.5 m before it", "seed 2 ice_mouth/delve/3/highland//v6 (776, -3189): 0.82 m, 5.5 m before it", "seed 2 roost_ledge/delve/3/highland//v6 (590, -3594): 0.92 m, 4.3 m before it", "seed 2 ice_mouth/delve/3/highland//v6 (-3496, -1991): 0.59 m, 5.3 m before it", "seed 3 mine_adit/delve/3/highland/imperial/v6 (-3250, -2128): 0.70 m, 7.6 m before it", "seed 3 ice_mouth/delve/3/highland//v6 (-3291, -1644): 0.51 m, 4.2 m before it", "seed 3 tower_door/hold/1/temperate/imperial/v6 (432, 544): 0.79 m, 6.4 m before it", "seed 3 ice_mouth/hold/2/highland//v6 (1858, -2990): 0.58 m, 4.2 m before it", "seed 4 lair_mouth/hold/2/highland//v6 (-771, -2604): 0.56 m, 1.0 m before it", "seed 4 ice_mouth/hold/2/highland//v6 (-1211, -2770): 0.52 m, 4.3 m before it", "seed 4 mine_adit/hold/2/highland/forgefolk/v6 (-668, -3184): 0.83 m, 9.4 m before it", "seed 4 roost_ledge/delve/3/highland//v6 (-1528, -1404): 0.53 m, 1.9 m before it", "seed 4 mine_adit/delve/3/highland/forgefolk/v6 (1078, -3076): 0.63 m, 9.5 m before it", "seed 5 mine_adit/delve/3/highland/imperial/v6 (-734, -3368): 0.96 m, 9.0 m before it", "seed 5 mine_adit/delve/3/highland/forgefolk/v6 (-1940, -3406): 0.50 m, 9.5 m before it", "seed 6 hive_mound/hold/2/highland//v6 (-48, -3628): 0.91 m, 7.2 m before it", "seed 6 geode_mouth/hold/2/arcane//v6 (3122, -2014): 0.64 m, 9.3 m before it", "seed 6 sea_cave_mouth/hold/2/highland//v6 (2328, -3656): 0.65 m, 6.9 m before it", "seed 6 ice_mouth/delve/3/highland//v6 (-2863, -1548): 0.93 m, 6.1 m before it"]
SUMMARY: 1 PASS, 1 FAIL
```

**test_rumours_journey: red (exit 1).** Every failing line, whole:
```
FAIL RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [ | mark:  | subject  | [false, 0, false, 0, 0, 0, ""]]
FAIL RJ5 Marta tells at most 3 a day, then retells  [told 0 last ]
FAIL RJ6 walking there resolves the rumour and rewords its mark  [ -> : ]
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["scene:row:who", "scene:row:bed", "farewell"] coin 130 -> 130 -> 130 cells 161 -> 161]
FAIL RJ10 quick load brings back the map and the rumour book as saved  [map 5aa85f6d/5aa85f6d book 0b82df4c/0b82df4c]
```

**test_site_ways_out: red (exit -15).** Every failing line, whole:
```
[FAIL] WY1 every place is left as its walk asks: { "none": 27, "bar": 6, "its own": 16 } -- [["site_8", "NOT_OWN_BOSS:pillar_troll/cave_troll"], ["site_7", "NOT_OWN_BOSS:pillar_troll/cave_troll"], ["site_11", "NOT_OWN_BOSS:pillar_troll/cave_troll"], ["site_4", "NOT_OWN_BOSS:pillar_troll/cave_troll"]]
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
```

10 pass, 7 not; SCRIPT ERROR lines 1; leaks at exit: test_rumours_journey, test_second_mouth_walked

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_barrow_end | PASS | 171 | 5.1 | 2 |
| test_barrow_mouth | PASS | 259 | 4.8 | 2 |
| test_boss_signs | **red** | 38 | 3.5 | 1 |
| test_db_lord_sees | PASS | 238 | 4.2 | 1 |
| test_db_lord_sheets | **red** | 242 | 4.3 | 1 |
| test_db_lord_told | PASS | 209 | 4.3 | 1 |
| test_db_lord_why | **red** | 123 | 4.1 | 1 |
| test_every_script_loads | PASS | 125 | 3.5 | 2 |
| test_first_looks | **red** | 39 | 3.5 | 2 |
| test_howe_rumour | PASS | 34 | 3.5 | 1 |
| test_mouth_walks | **red** | 618 | 3.7 | 1 |
| test_old_barrow | PASS | 124 | 4.1 | 1 |
| test_rumours_journey | **red** | 169 | 5.0 | 1 |
| test_second_mouth_walked | PASS | 321 | 5.9 | 1 |
| test_site_found_way | PASS | 234 | 4.0 | 2 |
| test_site_second_mouth | PASS | 259 | 3.9 | 1 |
| test_site_ways_out | **red** | 298 | 4.0 | 1 |

test_boss_signs:
```
CHECK FAIL BS1 three words or fewer for every stroke [["last_procession (hall)", "past_the_bier", 0, "Out of its way!", 1.18125, true, "Out of its way!"], ["last_procession (hall)", "past_the_bier", 1, "Out of its way!", 1.125, true, "Out of its way!"], ["last_procession (hall)", "along_the_floor", 2, "Out of its way!", 1.06875, true, "Out of its way!"], ["house_founder", "toll", 0, "On the fifth 
TEST boss_signs FAIL (15 checks, 1 failed)
```

test_db_lord_sheets:
```
  [FAIL] GP1 planted: a blow on her cloth is a blow like any, and LG3 is red
SUMMARY: 6 PASS, 1 FAIL
```

test_db_lord_why:
```
  [FAIL] LW1 grey_lady, from_the_sheet: the grit runs 0.0 m out, he was found at 2.1 m -- { &"came": true, &"rim": false, &"far": 0.0, &"stood": 2.11457705497742, &"fell": true, &"why": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer. No guard will hold that. Get clear. Her wreath lies on hers. Strike that one before it stands up; or be two steps away when it does
  [FAIL] LW1 smuggler_queen, : the grit runs 0.0 m out, he was found at 0.0 m -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "" }
  [FAIL] LW2 smuggler_queen:  -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "" }
  [FAIL] LP1 smuggler_queen, planted: no grit is seen
SUMMARY: 16 PASS, 4 FAIL
```

test_first_looks:
```
FAIL FL1: 233 files draw: 29 on the list, 192 in the account; nobody knows of: ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_barrow_refuge.gd", "res://world/dungeons/db/db_lord_thing.gd", "res://world/dungeons/db/howe_keeper.gd", "res://world/dungeons/db/lord_bowls.gd", "res://world/dungeons/db/lord_pieces.gd", "res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/
FIRST LOOKS 1 FAILED
```

test_mouth_walks:
```
  [FAIL] MW1 233 mouths of 6 countries, a step over 0.5 m on the way in: 23 ["seed 1 mine_adit/hold/1/highland/clanfolk/v6 (268, -1564): 0.69 m, 9.2 m before it", "seed 1 mine_adit/delve/3/arcane/hearthfolk/v6 (-2662, 2326): 0.56 m, 9.7 m before it", "seed 1 manor_steps/hold/2/temperate/imperial/v6 (-1608, 1656): 0.57 m, 6.3 m before it", "seed 2 warren_hole/delve/3/highland//v6 (294, -3652): 0.85
SUMMARY: 1 PASS, 1 FAIL
```

test_rumours_journey:
```
FAIL RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [ | mark:  | subject  | [false, 0, false, 0, 0, 0, ""]]
FAIL RJ5 Marta tells at most 3 a day, then retells  [told 0 last ]
FAIL RJ6 walking there resolves the rumour and rewords its mark  [ -> : ]
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["scene:row:who", "scene:row:bed", "farewell"] coin 130 -> 130 -> 130 cells 161 -> 161]
FAIL RJ10 quick load brings back the map and the rumour book as saved  [map 5aa85f6d/5aa85f6d book 0b82df4c/0b82df4c]
```

test_site_ways_out:
```
  [FAIL] WY1 every place is left as its walk asks: { "none": 27, "bar": 6, "its own": 16 } -- [["site_8", "NOT_OWN_BOSS:pillar_troll/cave_troll"], ["site_7", "NOT_OWN_BOSS:pillar_troll/cave_troll"], ["site_11", "NOT_OWN_BOSS:pillar_troll/cave_troll"], ["site_4", "NOT_OWN_BOSS:pillar_troll/cave_troll"]]
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
```

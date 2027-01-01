# Result 0101_095459_dungeons-why_gt3 (part, 1 to come, 10:30 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ a3896c308; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_db_lord_why__falls_20.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has the whole of this list, on a3896c308b.** test_site_ways_out ends in its known script error (no record yet): WY1, WY2 and the plants count.

**test_db_lord_sheets: red (exit 1).** Every failing line, whole:
```
[FAIL] GP1 planted: a blow on her cloth is a blow like any, and LG3 is red -- [0, 1, 0, 4, "", "recover", 0.9, false, 2.29809713363647]
SUMMARY: 6 PASS, 1 FAIL
```

**test_db_lord_why: red (exit 1).** Every failing line, whole:
```
[FAIL] LW3 bone_lich: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 1.95, &"stood": 1.59769880771637, &"fell": true, &"why": "Morvayne Who Reads in the Dark spreads its fingers low: it will sweep round it. No guard will hold that. Get clear. No shield holds it. Back, or roll through it.", &"tell": "Morvayne Who Reads in the Dark spreads its fingers low: it will sweep round it.", &"stroke": "hand", &"broke": "Morvayne Who Reads in the Dark spreads its fingers low: it will sweep round it. No guard will hold that. Get clear. No shield holds it. Back, or roll through it.", &"late": "The line runs over you, and every word of it is cold." }
[FAIL] LW3 naga_oracle: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 4.39, &"stood": 1.89109969139099, &"fell": true, &"why": "Qeshet the Oracle draws her tail back along the floor in a slow arc. No guard will hold that. Get clear. No shield holds it. Back, or roll over it.", &"tell": "Qeshet the Oracle draws her tail back along the floor in a slow arc.", &"stroke": "tail", &"broke": "Qeshet the Oracle draws her tail back along the floor in a slow arc. No guard will hold that. Get clear. No shield holds it. Back, or roll over it.", &"late": "Qeshet the Oracle rears to her full height, both arms up. Meet it: a blow like that can be turned. Her weight is all in the blow; turn it aside and she falls open." }
[FAIL] LW3 grey_lady: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 3.42, &"stood": 2.11457705497742, &"fell": true, &"why": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer. No guard will hold that. Get clear. Her wreath lies on hers. Strike that one before it stands up; or be two steps away when it does.", &"tell": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer.", &"stroke": "from_the_sheet", &"broke": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer. No guard will hold that. Get clear. Her wreath lies on hers. Strike that one before it stands up; or be two steps away when it does.", &"late": "Dame Cecily the Grey Lady lifts one long hand, slowly, to strike. Meet it: a blow like that can be turned. A steady blade turns it, and she forgets for a moment why she came." }
[FAIL] LW3 blight_source: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 2.54, &"stood": 2.10765981674194, &"fell": true, &"why": "The root at Sister Ivetta the First Sick\'s back draws in: it will lash round the whole floor. No guard will hold that. Get clear. Get out past the root\'s reach. It lies slack when it has struck.", &"tell": "The root at Sister Ivetta the First Sick\'s back draws in: it will lash round the whole floor.", &"stroke": "root", &"broke": "The root at Sister Ivetta the First Sick\'s back draws in: it will lash round the whole floor. No guard will hold that. Get clear. Get out past the root\'s reach. It lies slack when it has struck.", &"late": "Sister Ivetta the First Sick lifts the iron staff in both hands, black sap running down it. Meet it: a blow like that can be turned. Catch the staff or step aside: with both arms up the heart is bare." }
[FAIL] LW1 smuggler_queen, : the grit runs 0.0 m out, he was found at 0.0 m -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "No one blow did it: it was all the plain ones together. Keep your guard up between them, and strike when Sabine the Lantern has just struck." }
[FAIL] LW2 smuggler_queen:  -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "No one blow did it: it was all the plain ones together. Keep your guard up between them, and strike when Sabine the Lantern has just struck." }
[FAIL] LW3 smuggler_queen: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "No one blow did it: it was all the plain ones together. Keep your guard up between them, and strike when Sabine the Lantern has just struck." }
[FAIL] LP1 smuggler_queen, planted: no grit is seen
SUMMARY: 13 PASS, 8 FAIL
```

**test_site_ways_out: red (exit -15).** Every failing line, whole:
```
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
```

5 pass, 4 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_boss_signs | PASS | 36 | 3.5 | 1 |
| test_db_judge | PASS | 155 | 3.5 | 0 |
| test_db_lord_bier | PASS | 235 | 3.9 | 1 |
| test_db_lord_sheets | **red** | 313 | 4.3 | 1 |
| test_db_lord_sluice | PASS | 188 | 4.0 | 1 |
| test_db_lord_why | **red** | 234 | 4.1 | 1 |
| test_every_script_loads | PASS | 160 | 3.5 | 1 |
| test_mouth_walks | **red** | 699 | 3.7 | 1 |
| test_site_ways_out | **red** | 218 | 4.0 | 1 |

test_db_lord_sheets:
```
  [FAIL] GP1 planted: a blow on her cloth is a blow like any, and LG3 is red -- [0, 1, 0, 4, "", "recover", 0.9, false, 2.29809713363647]
SUMMARY: 6 PASS, 1 FAIL
```

test_db_lord_why:
```
  [FAIL] LW3 bone_lich: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 1.95, &"stood": 1.59769880771637, &"fell": true, &"why": "Morvayne Who Reads in the Dark spreads its fingers low: it will sweep round it. No guard will hold that. Get clear. No shield holds it. Back, or roll through it.", &"tell": "Morvayne Who Reads in the D
  [FAIL] LW3 naga_oracle: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 4.39, &"stood": 1.89109969139099, &"fell": true, &"why": "Qeshet the Oracle draws her tail back along the floor in a slow arc. No guard will hold that. Get clear. No shield holds it. Back, or roll over it.", &"tell": "Qeshet the Oracle draws her tail back a
  [FAIL] LW3 grey_lady: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 3.42, &"stood": 2.11457705497742, &"fell": true, &"why": "Dame Cecily the Grey Lady is under one of the sheets, and they are coming closer. No guard will hold that. Get clear. Her wreath lies on hers. Strike that one before it stands up; or be two steps away 
  [FAIL] LW3 blight_source: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": true, &"rim": true, &"far": 2.54, &"stood": 2.10765981674194, &"fell": true, &"why": "The root at Sister Ivetta the First Sick\'s back draws in: it will lash round the whole floor. No guard will hold that. Get clear. Get out past the root\'s reach. It lies slack when it has struck."
  [FAIL] LW1 smuggler_queen, : the grit runs 0.0 m out, he was found at 0.0 m -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "No one blow did it: it was all the plain ones together. Keep your guard up between them, and strike when Sabine the Lantern has just struck." }
  [FAIL] LW2 smuggler_queen:  -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "No one blow did it: it was all the plain ones together. Keep your guard up between them, and strike when Sabine the Lantern has just struck." }
  [FAIL] LW3 smuggler_queen: felled into a broken guard he is told of the blow that broke it, later not -- { &"came": false, &"rim": false, &"far": 0.0, &"stood": 0.0, &"fell": false, &"why": "", &"tell": "", &"stroke": "", &"broke": "No guard will hold that. Get clear.", &"late": "No one blow did it: it was all the plain ones together. Keep your guard up between them, and strike when Sabine the L
  [FAIL] LP1 smuggler_queen, planted: no grit is seen
SUMMARY: 13 PASS, 8 FAIL
```

test_mouth_walks:
```
  [FAIL] MW1 233 mouths of 6 countries, a step over 0.5 m on the way in: 43 ["seed 1 manor_steps/delve/3/highland/hearthfolk/v6 (-2434, -2744): 0.56 m, 8.0 m before it", "seed 1 mine_adit/delve/3/highland/hearthfolk/v6 (-1146, -2116): 0.55 m, 10.7 m before it", "seed 1 body/cliff_dwellings (2494, 2532): 0.70 m, 23.5 m before it", "seed 1 manor_steps/delve/3/temperate/clanfolk/v6 (2556, 1094): 0.52
SUMMARY: 1 PASS, 1 FAIL
```

test_site_ways_out:
```
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
```

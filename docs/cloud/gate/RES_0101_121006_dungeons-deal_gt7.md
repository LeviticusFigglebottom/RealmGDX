# RES 0101_121006_dungeons-deal_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 16:01 UTC. claude/prod-dungeons-lords 3557447dd. **Taken by GT7, 12:25 UTC: test_every_script_loads, test_site_deal, test_mouth_walks, test_lord_roofs, test_lord_rooms, test_db_bosses_unit; 12:32 UTC: places_table for all six worlds, test_db_lord_why as it stands and with 20 falls for each of the eleven lords.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **21 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**BU1 and BU42 are one matter, read from the message and DbBossBook.learn_use_change, not run again:** in these halls a part has the same move of its own as the part before it: bone_lich 2 and 3, naga_oracle 2 and 3, grey_lady 2 and 3. And last_procession's first part has "snuff" for its own, which that fight cannot do in its hall. A country's own deal of moves (the new commit) or the sheets must give these seven another.
**The table of places, first and most wanted: whole in RES_0101_121006_dungeons-deal_gt7_places.md;** all six worlds, seeds 1 and 2, no SCRIPT ERROR.
**test_site_deal:** SD2 finds 4 places dealt a lord of their own in its three countries and asks for more than 10 (nothing is wrong with the 4); SP1's planted fault is not caught, since without any dealing no lord comes more than three times there either. So few places stand in these countries that the suite has nothing to grip, I think; the table of places counts 35 to 40 a country.
**Newer commits (4de843922, 3f15a77ef) take this one's place for all but the walks and the falls,** as the lane says in 0101_130145; so test_lord_rooms is not run here, and the falls go on.
**The falls, test_db_lord_why -- --falls=20 --lord=...: line of falls and LW4 of each (the first is the suite as it stands):**
```
as it stands  SUMMARY: 21 PASS, 0 FAIL
    blight_source: 3 falls of 3, by { "staff": 3 }
    bone_lich: 3 falls of 3, by { "fist": 2, "hand": 1 }
    smuggler_queen: 3 falls of 3, by { "plain": 2, "heavy": 1 }
    naga_oracle: 3 falls of 3, by { "both": 3 }
    grey_lady: 3 falls of 3, by { "heavy": 3 }
  [PASS] LW4 15 falls, each told why; 13 by a stroke with its name -- []
basilisk  SUMMARY: 21 PASS, 0 FAIL
    basilisk: 20 falls of 20, by { "plain": 10, "heavy": 10 }
  [PASS] LW4 20 falls, each told why; 10 by a stroke with its name -- []
bog_hag  SUMMARY: 21 PASS, 0 FAIL
    bog_hag: 20 falls of 20, by { "plain": 15, "sweep": 5 }
  [PASS] LW4 20 falls, each told why; 5 by a stroke with its name -- []
roost_dragon  SUMMARY: 21 PASS, 0 FAIL
    roost_dragon: 20 falls of 20, by { "plain": 14, "sweep": 5, "heavy": 1 }
  [PASS] LW4 20 falls, each told why; 6 by a stroke with its name -- []
hive_queen  SUMMARY: 21 PASS, 0 FAIL
    hive_queen: 20 falls of 20, by { "plain": 13, "sweep": 5, "heavy": 2 }
  [PASS] LW4 20 falls, each told why; 7 by a stroke with its name -- []
gaoler  SUMMARY: 21 PASS, 0 FAIL
    gaoler: 20 falls of 20, by { "plain": 14, "heavy": 6 }
  [PASS] LW4 20 falls, each told why; 6 by a stroke with its name -- []
grey_lady  SUMMARY: 21 PASS, 0 FAIL
    grey_lady: 20 falls of 20, by { "heavy": 10, "from_the_sheet": 7, "sleeves": 3 }
  [PASS] LW4 20 falls, each told why; 20 by a stroke with its name -- []
rime_wight  SUMMARY: 21 PASS, 0 FAIL
    rime_wight: 20 falls of 20, by { "plain": 12, "heavy": 8 }
  [PASS] LW4 20 falls, each told why; 8 by a stroke with its name -- []
thorn_queen  SUMMARY: 21 PASS, 0 FAIL
    thorn_queen: 20 falls of 20, by { "plain": 13, "heavy": 7 }
  [PASS] LW4 20 falls, each told why; 7 by a stroke with its name -- []
sapper_captain  SUMMARY: 21 PASS, 0 FAIL
    sapper_captain: 20 falls of 20, by { "plain": 13, "heavy": 7 }
  [PASS] LW4 20 falls, each told why; 7 by a stroke with its name -- []
cult_hierophant  SUMMARY: 21 PASS, 0 FAIL
    cult_hierophant: 20 falls of 20, by { "plain": 13, "heavy": 7 }
  [PASS] LW4 20 falls, each told why; 7 by a stroke with its name -- []
smuggler_queen  SUMMARY: 21 PASS, 0 FAIL
    smuggler_queen: 20 falls of 20, by { "plain": 10, "sweep": 5, "heavy": 5 }
  [PASS] LW4 20 falls, each told why; 10 by a stroke with its name -- []
```

## Lines asked for

`places_table:old_empire`
```

```

`places_table:shattered_provinces`
```

```

`places_table:frontier_colonies`
```

```

`places_table:free_cities`
```

```

`places_table:dark_age`
```

```

`places_table:daggerfall_classic`
```

```

## Red
- `test_db_bosses_unit` rc 1, 44 s, 0 SCRIPT ERROR, peak 3563 MB, 2 beside at start
    - [FAIL] BU1 the boss data and text are sound: 30 bosses, 7 faults ["cannot_do_it_there:last_procession/1:snuff", "nothing_changes:bone_lich/2", "nothing_changes:bone_lich/3", "nothing_changes:naga_oracle/2", "nothing_changes:naga_oracle/3", "nothing_changes:grey_lady/2"]
    - [FAIL] BU42 every part of the 8 fights in a hall has a move of its own, twice shown, and the next part another: ["cannot_do_it_there:last_procession/1:snuff", "nothing_changes:bone_lich/2", "nothing_changes:bone_lich/3", "nothing_changes:naga_oracle/2", "nothing_changes:naga_oracle/3", "nothing_changes:grey_lady/2", "nothing_changes:grey_lady/3"]
    - SUMMARY: 45/47 PASS, 2 FAIL
- `test_site_deal` rc 1, 40 s, 0 SCRIPT ERROR, peak 3563 MB, 1 beside at start
    - [FAIL] SD2 4 places have a lord of their own dealt, and he stands there -- []
    - [FAIL] SP1 planted: nothing is dealt, and SD1 is red -- []
    - SUMMARY: 3 PASS, 2 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| places_table -- old_empire | 3557447dd | pass | 171 | 3.6 | 0 |
| places_table -- shattered_provinces | 3557447dd | pass | 171 | 3.7 | 0 |
| places_table -- frontier_colonies | 3557447dd | pass | 171 | 3.6 | 0 |
| test_every_script_loads | 3557447dd | pass | 126 | 3.6 | 0 |
| places_table -- free_cities | 3557447dd | pass | 207 | 3.6 | 0 |
| places_table -- dark_age | 3557447dd | pass | 185 | 3.6 | 0 |
| places_table -- daggerfall_classic | 3557447dd | pass | 181 | 3.7 | 0 |
| test_lord_roofs | 3557447dd | pass | 300 | 5.8 | 0 |
| test_mouth_walks | 3557447dd | pass | 515 | 3.8 | 0 |
| test_db_lord_why | 3557447dd | pass | 246 | 4.1 | 0 |
| test_db_lord_why -- 20 falls basilisk | 3557447dd | pass | 276 | 4.1 | 0 |
| test_db_lord_why -- 20 falls bog_hag | 3557447dd | pass | 201 | 4.0 | 0 |
| test_db_lord_why -- 20 falls roost_dragon | 3557447dd | pass | 209 | 4.2 | 0 |
| test_db_lord_why -- 20 falls hive_queen | 3557447dd | pass | 204 | 4.0 | 0 |
| test_db_lord_why -- 20 falls gaoler | 3557447dd | pass | 185 | 4.0 | 0 |
| test_db_lord_why -- 20 falls grey_lady | 3557447dd | pass | 229 | 4.2 | 0 |
| test_db_lord_why -- 20 falls rime_wight | 3557447dd | pass | 264 | 4.1 | 0 |
| test_db_lord_why -- 20 falls thorn_queen | 3557447dd | pass | 187 | 4.1 | 0 |
| test_db_lord_why -- 20 falls sapper_captain | 3557447dd | pass | 264 | 4.1 | 0 |
| test_db_lord_why -- 20 falls cult_hierophant | 3557447dd | pass | 191 | 4.0 | 0 |
| test_db_lord_why -- 20 falls smuggler_queen | 3557447dd | pass | 248 | 4.1 | 0 |

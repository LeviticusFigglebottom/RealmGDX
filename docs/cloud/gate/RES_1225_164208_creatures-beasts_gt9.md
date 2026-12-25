# Result 1225_164208_creatures-beasts_gt9 (complete, by GT9)
- branch: claude/prod-creatures-beasts @ 60dc12de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 3

**Taken by GT9, 16:55 UTC: test_creature_voices, test_data_packs, test_settlement_animals, test_we_settlement_sky, test_yard_animals.** What is not named here is free.

**test_data_packs, one row, the shipped cache alone:** the inn's key is 8cbb91b9 and no shipped file has it; bake on the final tree.

**test_creature_voices breaks off at a SCRIPT ERROR and never quits (the row rc=-15 is my stopping it after 21 minutes):** test_creature_voices.gd:174, "Invalid access to property or key 'pos' on a base object of type 'Nil'", right after the cockerel's crow: the beast it asks for next is not there. What stands after that line has not been judged.
**test_yard_animals, one row:** LEVEL, "nearly every wild one ... 0 of 0 across a step": it found no wild beast to judge, so the row has nothing to say.
test_settlement_animals, test_we_settlement_sky are green.

**The two seem to be one thing: there are no wild beasts in this tree's valley where the tests look.** Line 173 asks `wild.nearest("deer", Vector3.ZERO)` and gets nothing; test_yard_animals counts 0 wild ones of 0. Look at what fills the wild herds on 60dc12de before mending either test.
test_quarter_beasts and test_we_hamlet_sky not run here: replaced by 1225_182217 and 1225_184316 (GT8), newer commits of the lane.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_creature_voices | 60dc12de | **FAIL** rc=-15 | 1294 | 4.9 | 1 |
| test_data_packs | 60dc12de | **FAIL** rc=1 | 128 | 3.3 | 0 |
| test_settlement_animals | 60dc12de | pass | 133 | 3.2 | 0 |
| test_we_settlement_sky | 60dc12de | pass | 76 | 3.2 | 0 |
| test_yard_animals | 60dc12de | **FAIL** rc=1 | 114 | 4.5 | 0 |

**test_creature_voices** @ 60dc12de (rc=-15, 1294 s)
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
```

**test_data_packs** @ 60dc12de (rc=1, 128 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='8cbb91b9'
```

**test_yard_animals** @ 60dc12de (rc=1, 114 s)
```
  [FAIL] LEVEL :: and so has nearly every wild one (steep banks leave a few no choice) - 0 of 0 across a step
SUMMARY 18/19
```

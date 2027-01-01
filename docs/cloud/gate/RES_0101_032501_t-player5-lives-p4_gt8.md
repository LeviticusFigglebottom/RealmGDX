# Result 0101_032501_t-player5-lives-p4_gt8 (part, 6 to come, 03:25 UTC, by GT8)
- branch: claude/cloud-t-as-player-p4@7250ded8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_fix_companions | **FAIL** | 1 | 277 | 0 | 2 |

**test_fix_companions** (rc=1, 277 s)
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{  }]
FIX COMPANIONS: 10/11 passed
(tail)
  (comp_maren said nothing: button {  }, spoken [])
  (E would use comp:card:comp_maren near comp_vespera)
  (met {  }; he (21.1, 3.2, -10.5), comp_vespera nobody; E could take: rehost:smithy 26.5/2.6, rehost:campfire 127.1/2.6, rehost:quarry 137.8/2.6, rehost:prop:sparring_ring 44.8/2.6, rehost:prop:guild_strongbox 15.2/2.6, rehost:prop:war_council_table 54.2/2.6, rehost:prop:hunters_trailhead 98.2/2.6,
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{  }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 03:19 UTC: test_life_skills, test_life_factions, test_fix_forge, test_fix_lessons, test_fix_crime, test_life_bond, test_life_lines, test_fix_companions.** What is not named here is free.

**test_fix_companions: 10 of 11, FC9 "after a deed, talk gives each companion's own words" got none at all ({ }).** It and test_life_bond are asked anew on 2b3d5dc3 (0101_033400_t-player7-p4); they are played there and no more here.


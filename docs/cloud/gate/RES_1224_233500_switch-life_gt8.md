# Result 1224_233500_switch-life_gt8 (final, 03:42 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_fix_companions (REALM_REGION=0) | **FAIL** | 1 | 234 | 0 | 2 |
| test_crime_seen | PASS | 0 | 259 | 0 | 2 |
| test_fix_companions | **FAIL** | 1 | 285 | 0 | 2 |
| test_fix_crime | PASS | 0 | 321 | 0 | 2 |
| test_fix_forge | PASS | 0 | 187 | 0 | 1 |
| test_fix_lessons | PASS | 0 | 312 | 0 | 1 |
| test_groom_bound | PASS | 0 | 149 | 0 | 1 |
| test_laws_journey | PASS | 0 | 398 | 0 | 1 |
| test_life_bond | PASS | 0 | 425 | 0 | 2 |
| test_life_companions | PASS | 0 | 281 | 0 | 2 |
| test_life_factions | PASS | 0 | 1227 | 0 | 2 |
| test_life_family_home | PASS | 0 | 229 | 0 | 2 |
| test_life_inheritance | PASS | 0 | 536 | 0 | 2 |
| test_life_law | PASS | 0 | 486 | 0 | 2 |
| test_life_property | PASS | 0 | 155 | 0 | 2 |
| test_life_regard | PASS | 0 | 1068 | 0 | 2 |
| test_life_regard_station | PASS | 0 | 335 | 0 | 2 |
| test_life_silence | PASS | 0 | 240 | 0 | 2 |
| test_life_skills | PASS | 0 | 194 | 0 | 2 |
| test_realm_law_book | PASS | 0 | 37 | 0 | 0 |
| test_silence_rules | PASS | 0 | 37 | 0 | 0 |
| test_sleep_frame | PASS | 0 | 227 | 0 | 2 |
| test_stop_and_ask_tithe | PASS | 0 | 668 | 0 | 1 |
| test_stop_and_ask_toll | PASS | 0 | 198 | 0 | 1 |
| test_valley_life_hook | PASS | 0 | 95 | 0 | 1 |
| test_w_dear_morning | PASS | 0 | 91 | 0 | 1 |
| test_w_watch_comes | PASS | 0 | 107 | 0 | 1 |
| test_we_house_e2e | PASS | 0 | 160 | 0 | 2 |

**test_fix_companions (REALM_REGION=0)** (rc=1, 234 s)
```
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: true, words after the press '[@interact] Speak with Sister Maren', the inn's card open: false, slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
FIX COMPANIONS: 10/11 passed
(tail)
PASS FC6 Hilda's 300: shut while the purse is short; paid by her join button, she joins  [hint='Hilda Brennick wants 300 copper up front. Your purse holds 70.' paid=300]
PASS FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=Ser Alden of Oakhaven shakes their head. 'You already lead 4. There's no room for me.']
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: true, words after the press '[@interact] Speak with Sister Maren', the inn's card open: false, slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "com
PASS FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_bram": "Bram Ironheel: \"You\'d not have done that with the sergeant watching.\"", "comp_hilda": "Hilda Brennick: \"Do that again and we\'ll have words. Loud ones.\"" }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_crime_seen** (rc=0, 259 s)
```
FIX CRIME: 9/9 passed
```

**test_fix_companions** (rc=1, 285 s)
```
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 60 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
FIX COMPANIONS: 10/11 passed
(tail)
PASS FC6 Hilda's 300: shut while the purse is short; paid by her join button, she joins  [hint='Hilda Brennick wants 300 copper up front. Your purse holds 70.' paid=300]
PASS FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=Ser Alden of Oakhaven shakes their head. 'You already lead 4. There's no room for me.']
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 60 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
PASS FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_bram": "Bram Ironheel: \"No order made you do it. That\'s the trouble.\"", "comp_hilda": "Hilda Brennick: \"There\'s no glory in that. Only shame.\"" }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_fix_crime** (rc=0, 321 s)
```
FIX CRIME: 14/14 passed
```

**test_fix_forge** (rc=0, 187 s)
```
PASS FF8 0 SCRIPT ERRORs
```

**test_fix_lessons** (rc=0, 312 s)
```
PASS LS8 0 SCRIPT ERRORs
```

**test_groom_bound** (rc=0, 149 s)
```
GROOM BOUND: 7/7 passed
```

**test_laws_journey** (rc=0, 398 s)
```
```

**test_life_bond** (rc=0, 425 s)
```
LIFE BOND: 17/17 passed
```

**test_life_companions** (rc=0, 281 s)
```
LIFE COMPANIONS: 11/11 passed
```

**test_life_factions** (rc=0, 1227 s)
```
PASS F10 slept until the council sat on the living clock; cried in town and nailed to the notice board  [The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (5-0). The watch pays up to half again for a shift on the road, the funds running down over 28 days.]
PASS F11 the town changes, bounded: stall prices and the watch's pay follow what the council passed  [tariff true grain 3->2 (8 goods cheaper, relief 1500 bp) | watch true shift 27 cp (base 18) | 199 before]
LIFE FACTIONS: 17/17 passed
```

**test_life_family_home** (rc=0, 229 s)
```
LIFE FAMILY HOME: 16/16 passed
```

**test_life_inheritance** (rc=0, 536 s)
```
LIFE INHERITANCE: 14/14 passed
```

**test_life_law** (rc=0, 486 s)
```
LIFE LAW: 22/22 passed
```

**test_life_property** (rc=0, 155 s)
```
LIFE PROPERTY: 15/15 passed
```

**test_life_regard** (rc=0, 1068 s)
```
PASS RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 11, "grammar": 0 }]
```

**test_life_regard_station** (rc=0, 335 s)
```
```

**test_life_silence** (rc=0, 240 s)
```
LIFE SILENCE: 8/8 passed
```

**test_life_skills** (rc=0, 194 s)
```
LIFE SKILLS: 13/13 passed
```

**test_realm_law_book** (rc=0, 37 s)
```
```

**test_silence_rules** (rc=0, 37 s)
```
SILENCE RULES: 18/18 passed
```

**test_sleep_frame** (rc=0, 227 s)
```
SLEEP FRAME: 15/15 passed
```

**test_stop_and_ask_tithe** (rc=0, 668 s)
```
```

**test_stop_and_ask_toll** (rc=0, 198 s)
```
```

**test_valley_life_hook** (rc=0, 95 s)
```
LIFE HOOK: 5/5 passed
```

**test_w_dear_morning** (rc=0, 91 s)
```
```

**test_w_watch_comes** (rc=0, 107 s)
```
WATCH COMES: 9 passed, 0 failed
```

**test_we_house_e2e** (rc=0, 160 s)
```
```

**Taken by GT8 on claude/pc-country-on 4d04747b: test_crime_seen, test_fix_companions, test_fix_crime, test_fix_forge, test_fix_lessons, test_groom_bound, test_laws_journey, test_life_bond, test_life_companions, test_life_factions, test_life_family_home, test_life_inheritance.** What is not named here is not mine.

**GT8 has this whole list, 00:31 UTC: also test_life_law, test_life_property, test_life_regard, test_life_regard_station, test_life_silence, test_life_skills, test_realm_law_book, test_silence_rules, test_sleep_frame, test_stop_and_ask_tithe, test_stop_and_ask_toll, test_valley_life_hook, test_w_dear_morning, test_w_watch_comes, test_we_house_e2e.**
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_fix_companions | the tree's own: the same rows red with REALM_REGION=0 | FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: false, , slept 60 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp |
<!-- /whose -->


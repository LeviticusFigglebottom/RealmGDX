# Result 0101_094651_sk-after-b_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-sk-after @ 64174805; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **10 suites green, 4 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 10

**Taken by GT10, 09:54 UTC: test_road_life_journey, test_rumours_journey, test_land_killed, test_land_inn, test_road_killed_country, test_beast_alarm, test_we_beast_fear_e2e, test_we_way_meets_e2e, test_we_front_e2e, test_old_lairs, test_wild_arts, test_sk_magic_soaked, test_sk_perks_felt, test_struck_people.** What is not named here is free.
**test_rumours_journey is older than this join:** the rows RJ4, RJ5 and RJ6 are red in the same way on claude/prod-dungeons-lords 7b42c92862 (RES_0101_084528_dungeons-mound2_gt10, twice). RJ12 and RJ13 I have seen only here. (I may not write in INBOX_SK; the reds stand here and in the table.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_road_life_journey | 64174805 | pass | 449 | 5.4 | 0 |
| test_rumours_journey | 64174805 | **FAIL** rc=1 | 168 | 5.3 | 0 |
| test_land_killed | 64174805 | pass | 281 | 5.8 | 0 |
| test_land_inn | 64174805 | **FAIL** rc=1 | 313 | 5.8 | 0 |
| test_road_killed_country | 64174805 | pass | 180 | 5.8 | 0 |
| test_beast_alarm | 64174805 | pass | 473 | 6.1 | 0 |
| test_we_beast_fear_e2e [--fixed-fps 60] | 64174805 | pass | 355 | 5.6 | 0 |
| test_we_way_meets_e2e [--fixed-fps 60] | 64174805 | pass | 522 | 6.2 | 0 |
| test_we_front_e2e | 64174805 | **FAIL** rc=1 | 361 | 5.8 | 0 |
| test_old_lairs | 64174805 | pass | 144 | 3.7 | 0 |
| test_wild_arts | 64174805 | pass | 44 | 3.7 | 0 |
| test_sk_magic_soaked | 64174805 | pass | 160 | 5.2 | 0 |
| test_sk_perks_felt | 64174805 | **FAIL** rc=1 | 134 | 5.1 | 0 |
| test_struck_people | 64174805 | pass | 189 | 5.5 | 0 |
| test_rumours_journey (once more) | 64174805 | **FAIL** rc=1 | 201 | 5.2 | 0 |
| test_land_inn (once more) | 64174805 | **FAIL** rc=1 | 353 | 5.8 | 0 |
| test_we_front_e2e (once more) | 64174805 | **FAIL** rc=1 | 341 | 5.8 | 0 |
| test_sk_perks_felt (once more) | 64174805 | **FAIL** rc=1 | 134 | 5.2 | 0 |

**test_rumours_journey** @ 64174805 (rc=1, 168 s)
```
FAIL RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [ | mark:  | subject  | [false, 0, false, 0, 0, 0, ""]]
FAIL RJ5 Marta tells at most 3 a day, then retells  [told 0 last ]
FAIL RJ12 told aloud, no notice says it again: one word, the first time, that the map has it; planted, it does  [0 notices for 3 rumours, then 0]
FAIL RJ6 walking there resolves the rumour and rewords its mark  [ -> : ]
FAIL RJ13 whoever told him hears how it was, and says so once  [[{ "who": 72057594037927937, "text": "You have an honest face. Can you ask a man for money without starting a fight?", "kind": "errand" }]]
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["scene:keep:ways_marta", "scene:keep:wilkin_asked", "flagon:room", "menu:questions", "farewell"] coin 130 -> 130 -> 130 cells 161 -> 161]
FAIL RJ10 quick load brings back the map and the rumour book as saved  [map 5aa85f6d/5aa85f6d book 0b82df4c/0b82df4c]
```

**test_land_inn** @ 64174805 (rc=1, 313 s)
```
FAIL LI1 a cut at the one on the bench frightens them up  [none, ["Mind that blade!"], he at (-155.1357, 24.57199, -572.3967), they at (-155.6875, 24.5625, -573.1875)]
FAIL LI2 killed, and the body lies on the inn's floor  [down true, now dead, body at [-156.832763671875, 24.5, -573.61181640625], floor 24.56, the boards there nan; said ["Mind that blade!", "Easy, now! Easy!"]; last swing { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.42256259918213, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "resident:4610129419541351736", "contact_gap_m": -0.07846720576286, "contact_cl]
LAND INN: 2 FAILED
SUMMARY 4/6
```

**test_we_front_e2e** @ 64174805 (rc=1, 361 s)
```
FAIL FJ4c whoever is sent in is under a roof when it is here  [["most on the way at once", 5, "sent and still on the way at the hour", [8, 3], { "wendel_marsh": "wendel_marsh browsing to homes (at_home, then indoors), 65 m to go, 1.5 m/s, step 0 of 2", "odile_vane": "odile_vane kneeling_prayer to inn_tables (seated_drinking, then at), 9 m to go, 1.3 m/s, step 2 of 7", "ser_aldric": "ser_aldric bench_sitting to homes (at_home, then indoors), 9 m to go, 1.8 m/s, step 2 of 3" }, [[0, 0], [5, 5], [5, 5]]]]
```

**test_sk_perks_felt** @ 64174805 (rc=1, 134 s)
```
FAIL PF1 a thing of the valley's own, too high for anybody else: forward and jump, and he is on top of it; without the perk he ends at its foot  [{  } with {  } without {  }]
```

**test_rumours_journey (once more)** @ 64174805 (rc=1, 201 s)
```
FAIL RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [ | mark:  | subject  | [false, 0, false, 0, 0, 0, ""]]
FAIL RJ5 Marta tells at most 3 a day, then retells  [told 0 last ]
FAIL RJ12 told aloud, no notice says it again: one word, the first time, that the map has it; planted, it does  [0 notices for 3 rumours, then 0]
FAIL RJ6 walking there resolves the rumour and rewords its mark  [ -> : ]
FAIL RJ13 whoever told him hears how it was, and says so once  [[{ "who": 72057594037927937, "text": "You have an honest face. Can you ask a man for money without starting a fight?", "kind": "errand" }]]
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["scene:keep:ways_marta", "scene:keep:wilkin_asked", "flagon:room", "menu:questions", "farewell"] coin 130 -> 130 -> 130 cells 161 -> 161]
FAIL RJ10 quick load brings back the map and the rumour book as saved  [map 5aa85f6d/5aa85f6d book 0b82df4c/0b82df4c]
```

**test_land_inn (once more)** @ 64174805 (rc=1, 353 s)
```
FAIL LI1 a cut at the one on the bench frightens them up  [none, ["Easy, now! Easy!"], he at (-155.1468, 24.57199, -572.3967), they at (-155.6875, 24.5625, -573.1875)]
FAIL LI2 killed, and the body lies on the inn's floor  [down false, now idle, body at [0.0, -999.0, 0.0], floor 24.56, the boards there nan; said ["Easy, now! Easy!", "What are you doing? Put that away!", "Easy, now! Easy!", "Come on, then!", "Brandi is down! Stop, for pity\'s sake!"]; last swing { "hit": false, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.3, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "" }]
FAIL LI4 the next evening others sit there, the dead one does not  [2 there]
LAND INN: 3 FAILED
SUMMARY 3/6
```

**test_we_front_e2e (once more)** @ 64174805 (rc=1, 341 s)
```
FAIL FJ4c whoever is sent in is under a roof when it is here  [["most on the way at once", 6, "sent and still on the way at the hour", [8, 3], { "wendel_marsh": "wendel_marsh browsing to homes (at_home, then indoors), 65 m to go, 1.5 m/s, step 0 of 2", "odile_vane": "odile_vane kneeling_prayer to inn_tables (seated_drinking, then at), 9 m to go, 1.5 m/s, step 2 of 7", "ser_aldric": "ser_aldric bench_sitting to homes (at_home, then indoors), 10 m to go, 1.8 m/s, step 2 of 3" }, [[0, 0], [0, 0], [7, 6], [7, 6], [7, 6], [7, 6], [7, 6], [7, 6], [7, 5]]]]
```

**test_sk_perks_felt (once more)** @ 64174805 (rc=1, 134 s)
```
FAIL PF1 a thing of the valley's own, too high for anybody else: forward and jump, and he is on top of it; without the perk he ends at its foot  [{  } with {  } without {  }]
FAIL PF2 what everybody climbs takes him little over half the time and no wind  [{ "foot": (-6.09106, 3.0, 28.75181), "dir": (0.0, 0.0, 1.0), "rise": 1.375 } with { "up": 1.3750786781311, "ticks": 45, "wind": 0.0 } without { "up": 1.3750786781311, "ticks": 67, "wind": 3.1 }]
```

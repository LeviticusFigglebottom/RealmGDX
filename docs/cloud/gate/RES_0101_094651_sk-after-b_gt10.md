# Result 0101_094651_sk-after-b_gt10 (part, 12 to come, by GT10)
- branch: claude/cloud-sk-after @ 64174805; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 1 red at the first run, 12 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 09:54 UTC: test_road_life_journey, test_rumours_journey, test_land_killed, test_land_inn, test_road_killed_country, test_beast_alarm, test_we_beast_fear_e2e, test_we_way_meets_e2e, test_we_front_e2e, test_old_lairs, test_wild_arts, test_sk_magic_soaked, test_sk_perks_felt, test_struck_people.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_road_life_journey | 64174805 | pass | 449 | 5.4 | 0 |
| test_rumours_journey | 64174805 | **FAIL** rc=1 | 168 | 5.3 | 0 |
| test_land_killed | 64174805 | pass | 281 | 5.8 | 0 |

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

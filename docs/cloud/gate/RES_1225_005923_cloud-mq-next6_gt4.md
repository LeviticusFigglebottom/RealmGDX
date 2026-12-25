# Result 1225_005923_cloud-mq-next6_gt4 (final)
- branch: claude/cloud-mq-next6; run on 093efc5f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 9 pass, 2 not green; SCRIPT ERROR 0

**test_carters, 7 of 8: CA1 asks for the closed valley.** Its line 93 begins with `bd.roads_shut`, which is true only when no way leads to another town (`ValleyRoadTravel.roads_shut`: the country off), and wants the carters named in the notice's words. With the open country on by default the roads are open: everything else that the row prints is right (one notice, "A Hungry Season", for one town in want). Sending the grain by cart, the raiders, the save on the way, the arrival and the word of it (CA2 to CA8) are all green with the country. So for MQ to decide: the test sets the country off for CA1, or the row learns what the notice says when he can also ride there himself.

**test_key_as_told, 12 of 13: KT6.** The words "Work at the smithy" stand, E is pressed at 07:00, and no wage comes into the purse (108 copper, as before); the test's own line of state says a window is open afterwards. So the key opens something where it used to work the paid shift at once. Green on 4d04747b (the switch's lists, tonight): it came with batch 5 or with MQ. Not traced further; if the smith now offers a choice first, the row wants one key more.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_carters | - | RED (exit 1) | 190 | 4.4 | 0 | 1414 | 093efc5f |
| test_chroniclers_play | - | PASS | 332 | 4.6 | 0 | 1414 | 093efc5f |
| test_orientation_live | - | PASS | 306 | 5.1 | 0 | 4243 | 093efc5f |
| test_key_as_told | - | RED (exit 1) | 318 | 4.0 | 0 | 1414 | 093efc5f |
| test_z_one_on_the_way | - | PASS | 218 | 4.2 | 0 | 1414 | 093efc5f |
| test_save_released_formats | - | PASS | 49 | 3.0 | 0 | - | 093efc5f |
| test_m6_integrated | - | PASS | 40 | 2.9 | 0 | - | 093efc5f |
| test_life_law | - | PASS | 518 | 4.2 | 0 | 1414 | 093efc5f |
| test_war_brought | - | PASS | 684 | 4.6 | 0 | 2828 | 093efc5f |
| test_first_ten_minutes | - | PASS | 395 | 5.1 | 0 | 2828 | 093efc5f |
| test_story_play_war_2 | - | PASS | 574 | 5.5 | 0 | 1414 | 093efc5f |

test_carters, the failing lines:
```
FAIL CA1 only what can be done from here is posted, and its words name the way -- [["A Hungry Season"], false, true, [{ "settlement_id": 216172782113783818, "name": "Halidor", "measures": 13 }]]
CARTERS: 7/8 passed
```

test_key_as_told, the failing lines:
```
  [FAIL] [KT6] at "Work at the smithy" E works a paid shift  [1040100 min, 108 copper, 1 nights, window true, talk false, mounted false, below false]
```

# Result 1231_233408_dungeons-t43-p4_b_gt4 (FINAL)
- branch: claude/prod-dungeons-p4; run on 71e58950; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_howe_keeper | - | PASS | 167 | 4.1 | 0 | - | 71e58950 |
| test_db_lord_halls | - | PASS | 966 | 4.1 | 0 | - | 71e58950 |
| test_db_boss_duels | - | PASS | 1344 | 5.6 | 0 | - | 71e58950 |

test_howe_keeper, the lines asked for:
```
  [PASS] HK1 he stands in the room of the horses, by its wall, 2.5 m from the nearest door -- L0R06 { &"at": (353, 40, 540), &"wall": (353, 40, 524), &"into": (0, 0, 1) }
  [PASS] HK2 beside him the key reads what is scratched into the wall -- { &"kind": "k", &"id": "k|wall", &"pos": (8188.744, 2.51875, 523.9062) }
  [PASS] HK2 planted: from four metres off it does not
  [PASS] HK2 it is the king's own name, and whoever has read it knows him -- One name, over and over, in three different hands: Hrodgar.
  [PASS] HK3 while the king is up his first talk is due, and no other
  [PASS] HK1 and on the floor below nobody of him stands
  [PASS] HP1 planted: another place has no keeper
  [PASS] HK6 nobody has met him: the howe is as it is -- 1/L1R03/barrow_wight
  [PASS] HK4 he owns to the oil, and that is known from then on
  [PASS] HK3 laid to rest: the first talk gives way to the last -- ["howe_berend"]
  [PASS] HK4 a season's oil is his to pay, and the light stands again -- 284 of 320
  [PASS] HK4 and it is not paid twice
  [PASS] HK4 when the season's oil is burnt he asks again -- { "oil": ["About the oil for the howe.", "howe_berend_rest"] }
  [PASS] HK8 a lantern hangs before its mouth while the oil is paid, and none when it is burnt -- [true, false]
  [PASS] HK4 what Marta buys goes on by itself
  [PASS] HK3 cut down: that talk is due
  [PASS] HK5 the same day he is still there
  [PASS] HK5 days later he is at the Flagon, and the name is still on the wall
  [PASS] HK7 all his talks ask or do, he answers -- []
  [PASS] HK7 his name is in none of 18 lists of names -- []
SUMMARY: 20/20 PASS, 0 FAIL
```

test_db_lord_halls, the lines asked for:
```
SUMMARY: 15/15 PASS, 0 FAIL
```

test_db_boss_duels, the lines asked for:
```
SUMMARY: 10/10 PASS, 0 FAIL
```

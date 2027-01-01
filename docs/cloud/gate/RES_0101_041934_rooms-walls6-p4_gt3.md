# Result 0101_041934_rooms-walls6-p4_gt3 (FINAL, 04:39 UTC, by GT3)
- branch: claude/prod-rooms-inside-p4 @ 6f56c25a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL, by GT3. On 6f56c25a7f: test_town_home_walls green. test_life_home_country: HC11 is green at both village houses now, but the new row HC11w is red at the second one, hamlet_2_b112 and the only red of the suite.**

```
PASS HC11w s216172782113783841:settlement_hamlet_3_b53: its walls stand and its floor is known, 1.4 s after he asks
PASS HC11 s216172782113783841:settlement_hamlet_3_b53: at 657 places round it he is not in it, at 277 within he is  [told in [], offered {  }, lost within []]
PASS HC11p PLANTED: a metre wider, 57 of them are in it
FAIL HC11w s216172782113783835:settlement_hamlet_2_b112: its walls stand and its floor is known, 30.0 s after he asks
PASS HC11 s216172782113783835:settlement_hamlet_2_b112: at 993 places round it he is not in it, at 380 within he is  [told in [], offered {  }, lost within []]
PASS HC11p PLANTED: a metre wider, 149 of them are in it
```
There the test waits its thirty seconds and the house has no `floor`. The first half of the row (its walls stand) passed on cd23bdbe31 for this house or the row would have been red there; so what is missing is the floor: HouseFloor.read has not ended with one. By the code that happens when the reading leads past the house (`read_again`, and `open` after 40 tries of 500 ms, which is 20 s), read and not measured. In this house nobody is told wrongly all the same, because the first room's box covers the 380 places within.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_life_home_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_home_country | **red** | 924 | 6.2 | 1 |
| test_town_home_walls | PASS | 268 | 4.9 | 1 |

test_life_home_country:
```
FAIL HC11w s216172782113783835:settlement_hamlet_2_b112: its walls stand and its floor is known, 30.0 s after he asks
LIFE HOME COUNTRY: 1 FAILED
```

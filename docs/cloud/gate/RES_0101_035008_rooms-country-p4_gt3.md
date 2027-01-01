# Result 0101_035008_rooms-country-p4_gt3 (FINAL, 04:10 UTC, by GT3)
- branch: claude/prod-rooms-inside-p4 @ cd23bdbe3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_life_home_country on cd23bdbe31: HC11 is still red at the village house hamlet_3_b53, but for another reason. Everything else is green, 19 of 20 rows. FINAL.**

```
PASS HC11w s216172782113783841:settlement_hamlet_3_b53: its walls stand, 0.4 s after he asks
FAIL HC11 s216172782113783841:settlement_hamlet_3_b53: at 657 places round it he is not in it, at 277 within he is  [told in [], offered {  }, lost within [(-0.5, 0.0, 3.5), (-0.75, 0.0, 3.5), (-1.0, 0.0, 3.5), (-1.25, 0.0, 3.5), (-0.25, 0.0, 3.5), (0.0, 0.0, 3.5)]]
PASS HC11p PLANTED: a metre wider, 57 of them are in it
```
Now that the walk waits for the walls, nothing outside counts as in the house any more (told in [], offered {}). What is left are places within where he does not count as in it: the six the row prints all lie at 3.5 m behind the door (house space z), from x -1.25 to 0.0. `in_house` asks this house by its box, grown by 0.1 m, so the box ends short of where the floor ends. The row prints six only; how many there are it does not say.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_life_home_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_home_country | **red** | 892 | 6.1 | 1 |

test_life_home_country:
```
FAIL HC11 s216172782113783841:settlement_hamlet_3_b53: at 657 places round it he is not in it, at 277 within he is  [told in [], offered {  }, lost within [(-0.5, 0.0, 3.5), (-0.75, 0.0, 3.5), (-1.0, 0.0, 3.5), (-1.25, 0.0, 3.5), (-0.25, 0.0, 3.5), (0.0, 0.0, 3.5)]]
LIFE HOME COUNTRY: 1 FAILED
```

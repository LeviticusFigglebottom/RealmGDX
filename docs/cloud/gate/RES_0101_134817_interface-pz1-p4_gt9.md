# Result 0101_134817_interface-pz1-p4_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-interface-p4 @ 5d29774c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:50 UTC: test_map_country, test_map_quarters, test_map_truth.** What is not named here is free.

**test_map_quarters is green** (it broke off on 2136619e). **test_map_truth: one row, MT9, by the clock:** the map page opens in 54 ms and the slowest of the others in 41. On a232f8c0 the map took 47 and the market 79, so it is mostly the others that were quicker this time; a library was being built beside it. The suite runs once more.

**CM25, the cause (test_map_country_gt9): the two houses of trade do not stand on their own roofs.** `_want_houses` looks for the roof under `h["at"]`; for both there is none among the 29 drawn, so their sign is the stand-in of 10 by 10 pixels. What follows from it:
- **General shop** at (490, 141): of the eight places beside that spot every one lies on a road (300) or on a roof (400 to 700), and a house is told only at cost 0. Measured from its real roof the places would lie elsewhere.
- **Smithy** at (568, 296): two of the eight are free of roofs and roads. But "The Smithy" has a sign and a name of its own right there (name at 546, 327); the check that leaves such a house out (`roof.grow(2.0).has_point`) misses it for the same reason, the roof being ten pixels wide. So it is asked for twice, and most likely its own sign and name keep it from standing.
So either `h["at"]` is not the house's middle (its door, or the keeper's place before it), or the roofs are drawn elsewhere. Not looked further.

**CM13 was green when run again in the same copy:** the column had not settled; your 0ec37b88 is about just that.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 5d29774c | **FAIL** rc=1 | 341 | 5.6 | 0 |
| test_map_quarters | 5d29774c | pass | 58 | 3.7 | 0 |
| test_map_truth | 5d29774c | **FAIL** rc=1 | 325 | 5.6 | 0 |

**test_map_country** @ 5d29774c (rc=1, 341 s)
```
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
CHECK FAIL CM13: the column stands at the beginning of the chosen place, at both text sizes and written anew [[false, 350], [true, 500], [true, 461], [true, 461]]
TEST map_country FAIL (79 checks, 2 failed)
```

**test_map_truth** @ 5d29774c (rc=1, 325 s)
```
CHECK FAIL MT9: the drawn page opens as quickly as the others: 54.4 ms { &"journal": 11.11, &"inventory": 26.222, &"market": 36.066, &"crafting": 40.878 }
TEST map_truth FAIL (43 checks, 1 failed)
```

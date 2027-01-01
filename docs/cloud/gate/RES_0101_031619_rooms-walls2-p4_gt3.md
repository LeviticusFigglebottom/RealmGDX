# Result 0101_031619_rooms-walls2-p4_gt3 (FINAL, 03:34 UTC, by GT3)
- branch: claude/prod-rooms-inside-p4 @ c5b633b64; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL for these four, by GT3 on c5b633b647: three green, test_town_trade_rooms red.** ROOMS has mended it in 0110c22acc; 0101_033233 plays it there (GT4).

**test_town_trade_rooms is red, 27 of 33, at two of six trades: the smithy (VR2, VR3, VR4) and the farmstead barn (VR1, VR2, VR3).** The other four are entered, kept and left as they should be.

```
PASS VR1 smithy '[@interact] Go in at Dray's Forge'; Godric Dray (smith), Cuthbert (striker), Godric (apprentice), Ysolde (apprentice)  [Somebody is in]
FAIL VR2 smithy inside; Godric Dray at work 1.9 m from the door
FAIL VR3 smithy the keeper's own card, and one job done:   ['[@interact] Go in at Dray's Forge' ]
FAIL VR4 smithy 0 pieces tell of the trade  [[]; words for what is not there []]
FAIL VR1 farmstead_barn '[@interact] Go in at The Horseshoe Yard'; Godric Dray (smith), Cuthbert (striker), Godric (apprentice), Ysolde (apprentice)  [Somebody is in]
FAIL VR2 farmstead_barn inside; Joan Ashdown at work 3.0 m from the door
FAIL VR3 farmstead_barn the keeper's own card, and one job done:   ['[@interact] Look at the stalls' ]
```

**It comes with this branch.** The same suite on 16d9bf7e2f, the commit this branch stands on, is green, 33 of 33 (test_town_trade_rooms.base below): there the smith's card says "Visit Dray's Forge", the barn's "Visit The Horseshoe Yard", and a job is done at each. The run that was to print floor and tries was taken off when 0110c22acc came, so the cause was read in the code and not measured here.

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_town_home_walls, test_town_trade_rooms

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_house_outside | PASS | 151 | 4.7 | 1 |
| test_town_home_visits | PASS | 34 | 3.5 | 1 |
| test_town_home_walls | PASS | 254 | 4.9 | 1 |
| test_town_trade_rooms | **red** | 217 | 5.1 | 1 |
| test_town_trade_rooms.base | PASS | 226 | 5.1 | 1 |

test_town_trade_rooms:
```
FAIL VR2 smithy inside; Godric Dray at work 1.9 m from the door
FAIL VR3 smithy the keeper's own card, and one job done:   ['[@interact] Go in at Dray's Forge' ]
FAIL VR4 smithy 0 pieces tell of the trade  [[]; words for what is not there []]
FAIL VR1 farmstead_barn '[@interact] Go in at The Horseshoe Yard'; Godric Dray (smith), Cuthbert (striker), Godric (apprentice), Ysolde (apprentice)  [Somebody is in]
FAIL VR2 farmstead_barn inside; Joan Ashdown at work 3.0 m from the door
FAIL VR3 farmstead_barn the keeper's own card, and one job done:   ['[@interact] Look at the stalls' ]
```

# Result 0101_134817_interface-pz1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 5d29774c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:50 UTC: test_map_country, test_map_quarters, test_map_truth.** What is not named here is free.

**test_map_quarters is green** (it broke off on 2136619e). **test_map_truth: one row, MT9, by the clock:** the map page opens in 54 ms and the slowest of the others in 41. On a232f8c0 the map took 47 and the market 79, so it is mostly the others that were quicker this time; a library was being built beside it. **Once more, with one game beside it: red again, 48.9 ms against 43.0.** So not chance alone. The map page itself costs about the same in all three runs (47, 54, 49 ms); what passed on a232f8c0 was a slow market (79 ms then, 36 and 41 now). The map is simply the slowest of the five pages by 6 to 13 ms.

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
| test_map_country_gt9 (probe_why_no_house_is_told) | 5d29774c | **FAIL** rc=1 | 460 | 5.8 | 0 |
| test_map_truth (again) | 5d29774c | **FAIL** rc=1 | 277 | 5.4 | 0 |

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

**test_map_country_gt9 (probe_why_no_house_is_told)** @ 5d29774c (rc=1, 460 s)
```
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
TEST map_country FAIL (79 checks, 1 failed)
```

test_map_country_gt9 (probe_why_no_house_is_told) @ 5d29774c, lines asked for:
```
GT9 house General shop mark [P: (485.0515, 135.8233), S: (10.0, 10.0)] pile [P: (485.0515, 135.8233), S: (10.0, 10.0)] over none keys ["what", "at", "h", "roof", "text", "word", "id", "rank", "mark", "label", "pile", "px"]
GT9 house Smithy mark [P: (562.7971, 291.3143), S: (10.0, 10.0)] pile [P: (562.7971, 291.3143), S: (10.0, 10.0)] over none keys ["what", "at", "h", "roof", "text", "word", "id", "rank", "mark", "label", "pile", "px"]
GT9 canvas (1008.0, 564.0) span [P: (-106.6557, -53.79274), S: (220.4115, 123.3255)] roofs 29 ways 242 rows ["hero:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "goal:A Bed for the Night@[P: (264.7298, 125.6089), S: (82.0, 42.0)]", "town:Belorgard@[P: (377.7649, 204.0084), S: (96.0, 25.0)]", "landmark:The Sunken Flagon@[P: (172.3026, 169.6961), S: (137.0, 20.0)]", "landmark:The Smithy@[P: (545.8767, 327.3306), S: (85.0, 20.0)]", "call:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "hint:@[P: (0.0, 0.0), S: (0.0, 0.0)]", "landmark:Market Cross@[P: (478.4753, 168.5466), S: (100.0, 20.0)]", "house:General shop@[P: (0.0, 0.0), S: (0.0, 0.0)]", "house:Smithy@[P: (0.0, 0.0), S: (0.0, 0.0)]"]
GT9   beside [P: (445.0515, 146.8233), S: (90.0, 16.0)]: on land 300, roofs hit 0, in page true
GT9   beside [P: (494.0515, 132.8233), S: (90.0, 16.0)]: on land 700, roofs hit 2, in page true
GT9   beside [P: (396.0515, 132.8233), S: (90.0, 16.0)]: on land 700, roofs hit 2, in page true
GT9   beside [P: (445.0515, 118.8233), S: (90.0, 16.0)]: on land 300, roofs hit 0, in page true
GT9   beside [P: (492.0515, 143.8233), S: (90.0, 16.0)]: on land 700, roofs hit 1, in page true
GT9   beside [P: (398.0515, 143.8233), S: (90.0, 16.0)]: on land 700, roofs hit 2, in page true
GT9   beside [P: (492.0515, 119.8233), S: (90.0, 16.0)]: on land 300, roofs hit 0, in page true
GT9   beside [P: (398.0515, 119.8233), S: (90.0, 16.0)]: on land 700, roofs hit 2, in page true
GT9   beside [P: (541.2971, 302.3143), S: (53.0, 16.0)]: on land 0, roofs hit 0, in page true
GT9   beside [P: (571.7971, 288.3143), S: (53.0, 16.0)]: on land 400, roofs hit 2, in page true
GT9   beside [P: (510.7971, 288.3143), S: (53.0, 16.0)]: on land 300, roofs hit 0, in page true
GT9   beside [P: (541.2971, 274.3143), S: (53.0, 16.0)]: on land 400, roofs hit 2, in page true
GT9   beside [P: (569.7971, 299.3143), S: (53.0, 16.0)]: on land 0, roofs hit 0, in page true
GT9   beside [P: (512.7971, 299.3143), S: (53.0, 16.0)]: on land 300, roofs hit 0, in page true
GT9   beside [P: (569.7971, 275.3143), S: (53.0, 16.0)]: on land 400, roofs hit 2, in page true
GT9   beside [P: (512.7971, 275.3143), S: (53.0, 16.0)]: on land 300, roofs hit 0, in page true
CM25: on roofs { true: ["A Bed for the Night", "Market Cross"], false: [] }; houses told [] of 2
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
CHECK ok   CM25: no name lies on a house while there is free ground; planted: they do { true: ["A Bed for the Night", "Market Cross"], false: [] }
CHECK ok   CM13: the column stands at the beginning of the chosen place, at both text sizes and written anew [[true, 350], [true, 500], [true, 461], [true, 461]]
```

**test_map_truth (again)** @ 5d29774c (rc=1, 277 s)
```
CHECK FAIL MT9: the drawn page opens as quickly as the others: 48.9 ms { &"journal": 20.362, &"inventory": 35.535, &"market": 40.732, &"crafting": 42.952 }
TEST map_truth FAIL (43 checks, 1 failed)
```

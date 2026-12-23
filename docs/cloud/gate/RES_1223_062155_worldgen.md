# Result 1223_062155_worldgen (06:41 UTC, by GT3)
- branch: claude/prod-worldgen-near @ f108f742; Godot 4.8-beta5 Linux headless (no GPU), up to 3 other jobs beside; SCRIPT ERROR 0
- test_country_holds, empty: **green**, 0 SCRIPT ERROR
- test_country_holds, warm: **green**, 0 SCRIPT ERROR

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_region_far | PASS | 116 | 3.8 |
| test_town_variants | PASS | 8 | 0.6 |
| test_region_safety | PASS | 167 | 3.3 |
| test_finished_houses | PASS | 20 | 0.8 |
| test_settlement_build | PASS | 88 | 4.0 |
| test_region_sites | PASS | 101 | 2.2 |
| test_region_sweep | PASS | 261 | 2.2 |
| data_tools | PASS | 525 | 1.8 |

test_country_holds, empty:
```
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 61.8 s; at most 38 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 22 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
ok   C3 house by house it is the one made in plan order (15412 corners, 15412; no colour further off than 0.0000)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
ok   C5 every site whole or a silhouette, never neither or both, in every frame of the ride (0 frames bad; first: )
     turned whole at (m): { "poi_shipwreck_319_-477": 505.784859730109, "settlement_hamlet_1_g0_2": 482.659532804049, "poi_waystation_-155_-564": 434.319830855915, "settlement_hamlet_2_c": 481.921512780671, "settlement_hamlet_2_g-1_-1": 541.431976881408, "settlement_hamlet_1_g1_0": 434.997043932855, "settlement_hamlet_1_g-1_0": 445.324898166897, "settlement_hamlet_1_c": 434.352066277331, "settlement_hamlet_1_g0_0": 452.194141776384, "settlement_hamlet_1_g0_-1": 466.097219917043, "settlement_hamlet_1_g1_-1": 467.653299639114, "settlement_hamlet_1_g-1_-1": 481.625137329102, "settlement_hamlet_1_
ok   C5 settlement_hamlet_1_c turned whole 434 m before the rider
ok   C6 the second visit holds 27 houses at most, the first 34
ok   C6 home again, 19 and 19 houses are held (near home: 38); static memory 3521 and 3544 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@12198 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12198 set down at (60.00, 26.75, -700.00) after 8.7 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 
ok   C7 the card says what is being built, in 12 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 8.7 s, and it stands whole
ok   C7 while one is held 3 houses are made at a time (1 in play, planted: held_growers = growers)
ValleyWorld arrival: @CharacterBody3D@12198 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12198 set down at (60.00, 26.75, -700.00) after 10.9 s
ok   C8 made while another plays: 1 houses at a time at most (in play 1), 0 frames with the card's budget
ok   C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: PASS (20/20)
```

test_country_holds, warm:
```
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     53 sites, 68 kinds of house in the country, 38 of them near home; the largest place settlement_hamlet_1_c, 12 kinds, 677 m off
ok   C1 every silhouette stands after 28.2 s; at most 38 houses were held for it (near home 38, allowed 50, in the country 68)
ok   C2 at home 36 houses are held, the sites near need 38
ok   C2 two hundred more places far off: 21 kinds wanted at home, 21 before
ok   C2 planted, every site wanted as it once was: 253
ok   C3 the largest place's silhouette and all its houses are on disk
ok   C3 house by house it is the one made in plan order (15412 corners, 15412; no colour further off than 0.0000)
ok   C4 a house let go leaves its door, chimney and lamps, and nothing heavy
ok   C4 it comes back the same
ok   C4 a burnt house is a kind of its own, on disk too
ok   C5 every site whole or a silhouette, never neither or both, in every frame of the ride (0 frames bad; first: )
     turned whole at (m): { "poi_shipwreck_319_-477": 502.165745449063, "settlement_hamlet_1_g0_2": 481.164528172578, "poi_waystation_-155_-564": 433.066899389029, "settlement_hamlet_2_c": 483.220950843235, "settlement_hamlet_2_g-1_-1": 543.461372538114, "settlement_hamlet_1_g1_0": 434.318125812511, "settlement_hamlet_1_g-1_0": 442.818030347138, "settlement_hamlet_1_c": 423.061118283729, "settlement_hamlet_1_g0_0": 440.805211865886, "settlement_hamlet_1_g0_-1": 454.616400754101, "settlement_hamlet_1_g1_-1": 456.27592714407, "settlement_hamlet_1_g-1_-1": 469.653213500977, "settlement_hamlet_1_g
ok   C5 settlement_hamlet_1_c turned whole 423 m before the rider
ok   C6 the second visit holds 27 houses at most, the first 34
ok   C6 home again, 19 and 19 houses are held (near home: 38); static memory 3449 and 3449 MB
ok   C6 it does not grow from one visit to the next
ok   C7 planted: before the arrival nothing stands there, and houses_stand says so
ValleyWorld arrival: @CharacterBody3D@12197 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12197 set down at (60.00, 26.75, -700.00) after 9.0 s
     the card said: What stands close by is being raised: 0 of 12 kinds of building have their timbers up. / What stands close by is being raised: 1 of 12 kinds of building have their timbers up. / What stands close by is being raised: 2 of 12 kinds of building have their timbers up. / What stands close by is being raised: 3 of 12 kinds of building have their timbers up. / What stands close by is being raised: 4 of 12 kinds of building have their timbers up. / What stands close by is being raised: 5 of 12 kinds of building have their timbers up. / What stands close by is being raised: 6 of 12 
ok   C7 the card says what is being built, in 13 different lines, and nothing once it stands
ok   C7 set down in settlement_hamlet_1_c after 9.0 s, and it stands whole
ok   C7 while one is held 3 houses are made at a time (1 in play, planted: held_growers = growers)
ValleyWorld arrival: @CharacterBody3D@12197 held at (60.00, 26.75, -700.00) until the ground there is live
ValleyWorld arrival: @CharacterBody3D@12197 set down at (60.00, 26.75, -700.00) after 14.0 s
ok   C8 made while another plays: 1 houses at a time at most (in play 1), 0 frames with the card's budget
ok   C5 planted, each house four seconds slow to read: whole only 0 m off, and its silhouette till then
COUNTRY HOLDS: PASS (20/20)
```

## Notes
- **All green: test_country_holds with an empty folder and warm in the same one, and every other suite so far.** On bda6c70a C3, C5 and C6 were red (1223_053021).
- The memory rounds (late_ground, held 8, 1, 3, three times) run alone on the box after the motion suites; they stand here as they come.
- data_tools: 78 of 78 gates.

## Continued by the new GT3 session

# Result 1223_062155_worldgen (part, 3 to come, 14:39 UTC, by GT3)
- branch: claude/prod-worldgen-near @ f108f742f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

6 pass, 0 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| mem_r1_held1 | PASS | 170 | 6.1 | 0 |
| mem_r1_held3 | PASS | 173 | 6.0 | 0 |
| mem_r1_held8 | PASS | 172 | 6.1 | 0 |
| mem_r2_held1 | PASS | 171 | 5.7 | 0 |
| mem_r2_held3 | PASS | 180 | 6.1 | 0 |
| mem_r2_held8 | PASS | 179 | 6.2 | 0 |

mem_r1_held1:
```
G round 0 jump to (-72.0, 858.0): live after 2.4 s, 323 frames, longest 204 ms; { "page ready": 910, "block asked for": 910, "block built": 2418 }; its job 274.646 ms by { "ground": 41.048, "water": 0.774, "heights": 2.655, "flora": 213.308, "cover": 0.008, "roadside": 10.16 }
G    static memory 2216 MB when its ground was in, 4309 at most after that, 4257 when whole
G    let go after 2.5 s (in), 1 houses grown in that time; whole round about after 39.5 s (whole)
G round 0 jump to (287.0, -610.0): live after 1.0 s, 140 frames, longest 17 ms; { "page ready": 867, "block asked for": 867, "block built": 1023 }; its job 144.721 ms by { "ground": 17.038, "water": 0.184, "heights": 2.549, "flora": 117.541, "cover": 0.009, "roadside": 0.066 }
G    static memory 3109 MB when its ground was in, 4208 at most after that, 4008 when whole
G    let go after 12.5 s (in), 24 houses grown in that time; whole round about after 32.0 s (whole)
G round 1 jump to (-72.0, 858.0): live after 0.8 s, 112 frames, longest 14 ms; { "page ready": 619, "block asked for": 619, "block built": 847 }; its job 223.354 ms by { "ground": 38.569, "water": 0.852, "heights": 2.328, "flora": 172.492, "cover": 0.008, "roadside": 8.083 }
G    static memory 3205 MB when its ground was in, 4823 at most after that, 4785 when whole
G    let go after 0.9 s (in), 0 houses grown in that time; whole round about after 27.6 s (whole)
G round 1 jump to (287.0, -610.0): live after 1.7 s, 231 frames, longest 15 ms; { "page ready": 821, "block asked for": 821, "block built": 1656 }; its job 118.06 ms by { "ground": 16.705, "water": 0.169, "heights": 2.483, "flora": 97.582, "cover": 0.008, "roadside": 0.052 }
G    static memory 3706 MB when its ground was in, 4394 at most after that, 3900 when whole
G    let go after 3.6 s (in), 0 houses grown in that time; whole round about after 27.0 s (whole)
PEAK_RSS_KB 6409540
```

mem_r1_held3:
```
G round 0 jump to (-72.0, 858.0): live after 4.1 s, 516 frames, longest 211 ms; { "page ready": 1219, "block asked for": 1219, "block built": 4138 }; its job 426.995 ms by { "ground": 45.364, "water": 0.136, "heights": 2.517, "flora": 353.946, "cover": 0.007, "roadside": 19.32 }
G    static memory 2329 MB when its ground was in, 4265 at most after that, 4239 when whole
G    let go after 4.5 s (in), 5 houses grown in that time; whole round about after 41.9 s (whole)
G round 0 jump to (287.0, -610.0): live after 1.4 s, 189 frames, longest 33 ms; { "page ready": 913, "block asked for": 913, "block built": 1402 }; its job 197.97 ms by { "ground": 23.894, "water": 0.476, "heights": 2.611, "flora": 161.753, "cover": 0.017, "roadside": 0.073 }
G    static memory 4196 MB when its ground was in, 4444 at most after that, 3793 when whole
G    let go after 8.9 s (in), 21 houses grown in that time; whole round about after 34.9 s (whole)
G round 1 jump to (-72.0, 858.0): live after 0.9 s, 114 frames, longest 14 ms; { "page ready": 629, "block asked for": 629, "block built": 870 }; its job 224.504 ms by { "ground": 39.519, "water": 0.15, "heights": 2.478, "flora": 172.594, "cover": 0.007, "roadside": 8.517 }
G    static memory 3056 MB when its ground was in, 4717 at most after that, 4716 when whole
G    let go after 0.9 s (in), 0 houses grown in that time; whole round about after 25.9 s (whole)
G round 1 jump to (287.0, -610.0): live after 1.7 s, 239 frames, longest 15 ms; { "page ready": 842, "block asked for": 842, "block built": 1712 }; its job 126.483 ms by { "ground": 17.185, "water": 0.161, "heights": 2.622, "flora": 105.313, "cover": 0.016, "roadside": 0.057 }
G    static memory 3596 MB when its ground was in, 4424 at most after that, 4010 when whole
G    let go after 3.8 s (in), 0 houses grown in that time; whole round about after 27.6 s (whole)
PEAK_RSS_KB 6258016
```

mem_r1_held8:
```
G round 0 jump to (-72.0, 858.0): live after 4.8 s, 663 frames, longest 192 ms; { "page ready": 896, "block asked for": 896, "block built": 4843 }; its job 384.832 ms by { "ground": 48.356, "water": 0.345, "heights": 2.577, "flora": 311.257, "cover": 0.008, "roadside": 12.448 }
G    static memory 2519 MB when its ground was in, 4283 at most after that, 4271 when whole
G    let go after 6.1 s (in), 14 houses grown in that time; whole round about after 42.0 s (whole)
G round 0 jump to (287.0, -610.0): live after 2.8 s, 392 frames, longest 28 ms; { "page ready": 1298, "block asked for": 1298, "block built": 2800 }; its job 131.693 ms by { "ground": 26.72, "water": 0.176, "heights": 2.733, "flora": 95.396, "cover": 0.007, "roadside": 0.05 }
G    static memory 4414 MB when its ground was in, 4451 at most after that, 4001 when whole
G    let go after 6.4 s (in), 0 houses grown in that time; whole round about after 31.5 s (whole)
G round 1 jump to (-72.0, 858.0): live after 1.0 s, 134 frames, longest 14 ms; { "page ready": 747, "block asked for": 747, "block built": 988 }; its job 222.337 ms by { "ground": 38.072, "water": 0.142, "heights": 2.506, "flora": 172.216, "cover": 0.008, "roadside": 8.356 }
G    static memory 3153 MB when its ground was in, 4755 at most after that, 4708 when whole
G    let go after 1.0 s (in), 0 houses grown in that time; whole round about after 26.6 s (whole)
G round 1 jump to (287.0, -610.0): live after 1.7 s, 244 frames, longest 15 ms; { "page ready": 792, "block asked for": 792, "block built": 1744 }; its job 117.569 ms by { "ground": 17.45, "water": 0.183, "heights": 2.534, "flora": 96.183, "cover": 0.009, "roadside": 0.052 }
G    static memory 3668 MB when its ground was in, 4429 at most after that, 3941 when whole
G    let go after 3.7 s (in), 0 houses grown in that time; whole round about after 26.5 s (whole)
PEAK_RSS_KB 6400692
```

mem_r2_held1:
```
G round 0 jump to (-72.0, 858.0): live after 2.0 s, 263 frames, longest 205 ms; { "page ready": 906, "block asked for": 906, "block built": 2003 }; its job 249.54 ms by { "ground": 38.311, "water": 0.284, "heights": 2.607, "flora": 193.233, "cover": 0.009, "roadside": 9.49 }
G    static memory 2203 MB when its ground was in, 4313 at most after that, 4287 when whole
G    let go after 2.1 s (in), 1 houses grown in that time; whole round about after 37.5 s (whole)
G round 0 jump to (287.0, -610.0): live after 1.2 s, 163 frames, longest 15 ms; { "page ready": 957, "block asked for": 957, "block built": 1172 }; its job 140.554 ms by { "ground": 17.349, "water": 0.458, "heights": 2.655, "flora": 112.462, "cover": 0.011, "roadside": 0.067 }
G    static memory 3124 MB when its ground was in, 4178 at most after that, 3959 when whole
G    let go after 10.6 s (in), 24 houses grown in that time; whole round about after 33.7 s (whole)
G round 1 jump to (-72.0, 858.0): live after 1.0 s, 139 frames, longest 15 ms; { "page ready": 799, "block asked for": 799, "block built": 1033 }; its job 232.329 ms by { "ground": 41.139, "water": 0.139, "heights": 2.539, "flora": 179.048, "cover": 0.008, "roadside": 8.468 }
G    static memory 3097 MB when its ground was in, 4945 at most after that, 4933 when whole
G    let go after 1.1 s (in), 0 houses grown in that time; whole round about after 29.8 s (whole)
G round 1 jump to (287.0, -610.0): live after 1.6 s, 217 frames, longest 16 ms; { "page ready": 863, "block asked for": 863, "block built": 1561 }; its job 100.095 ms by { "ground": 16.447, "water": 0.112, "heights": 1.981, "flora": 80.551, "cover": 0.008, "roadside": 0.049 }
G    static memory 3883 MB when its ground was in, 4429 at most after that, 4025 when whole
G    let go after 3.1 s (in), 0 houses grown in that time; whole round about after 26.0 s (whole)
PEAK_RSS_KB 6008564
```

mem_r2_held3:
```
G round 0 jump to (-72.0, 858.0): live after 4.0 s, 490 frames, longest 230 ms; { "page ready": 1126, "block asked for": 1126, "block built": 4038 }; its job 208.158 ms by { "ground": 31.847, "water": 0.157, "heights": 2.039, "flora": 161.101, "cover": 0.008, "roadside": 8.288 }
G    static memory 2308 MB when its ground was in, 4267 at most after that, 4222 when whole
G    let go after 4.5 s (in), 4 houses grown in that time; whole round about after 43.7 s (whole)
G round 0 jump to (287.0, -610.0): live after 1.5 s, 193 frames, longest 23 ms; { "page ready": 1127, "block asked for": 1127, "block built": 1496 }; its job 163.418 ms by { "ground": 17.614, "water": 1.007, "heights": 2.56, "flora": 134.734, "cover": 0.009, "roadside": 0.083 }
G    static memory 4182 MB when its ground was in, 4368 at most after that, 3849 when whole
G    let go after 8.4 s (in), 22 houses grown in that time; whole round about after 33.7 s (whole)
G round 1 jump to (-72.0, 858.0): live after 1.1 s, 142 frames, longest 15 ms; { "page ready": 804, "block asked for": 804, "block built": 1053 }; its job 232.907 ms by { "ground": 38.985, "water": 0.155, "heights": 2.602, "flora": 181.337, "cover": 0.009, "roadside": 8.551 }
G    static memory 3066 MB when its ground was in, 4727 at most after that, 4715 when whole
G    let go after 1.1 s (in), 0 houses grown in that time; whole round about after 28.3 s (whole)
G round 1 jump to (287.0, -610.0): live after 1.8 s, 245 frames, longest 14 ms; { "page ready": 800, "block asked for": 800, "block built": 1761 }; its job 123.16 ms by { "ground": 17.65, "water": 0.143, "heights": 2.537, "flora": 101.555, "cover": 0.01, "roadside": 0.061 }
G    static memory 3629 MB when its ground was in, 4384 at most after that, 4006 when whole
G    let go after 3.9 s (in), 0 houses grown in that time; whole round about after 27.4 s (whole)
PEAK_RSS_KB 6373016
```

mem_r2_held8:
```
G round 0 jump to (-72.0, 858.0): live after 7.6 s, 929 frames, longest 218 ms; { "page ready": 1106, "block asked for": 1106, "block built": 7600 }; its job 471.193 ms by { "ground": 36.864, "water": 1.039, "heights": 6.287, "flora": 400.742, "cover": 0.014, "roadside": 11.633 }
G    static memory 2519 MB when its ground was in, 4308 at most after that, 4227 when whole
G    let go after 9.5 s (in), 15 houses grown in that time; whole round about after 47.4 s (whole)
G round 0 jump to (287.0, -610.0): live after 3.8 s, 495 frames, longest 42 ms; { "page ready": 1626, "block asked for": 1626, "block built": 3831 }; its job 131.149 ms by { "ground": 17.013, "water": 0.326, "heights": 2.614, "flora": 104.065, "cover": 0.009, "roadside": 0.064 }
G    static memory 4474 MB when its ground was in, 4504 at most after that, 3989 when whole
G    let go after 7.2 s (in), 0 houses grown in that time; whole round about after 33.7 s (whole)
G round 1 jump to (-72.0, 858.0): live after 1.1 s, 147 frames, longest 14 ms; { "page ready": 789, "block asked for": 789, "block built": 1085 }; its job 231.314 ms by { "ground": 38.441, "water": 0.134, "heights": 2.583, "flora": 180.4, "cover": 0.007, "roadside": 8.672 }
G    static memory 3191 MB when its ground was in, 4688 at most after that, 4650 when whole
G    let go after 1.1 s (in), 0 houses grown in that time; whole round about after 26.7 s (whole)
G round 1 jump to (287.0, -610.0): live after 2.1 s, 296 frames, longest 14 ms; { "page ready": 847, "block asked for": 847, "block built": 2096 }; its job 128.264 ms by { "ground": 18.882, "water": 0.367, "heights": 2.607, "flora": 104.887, "cover": 0.009, "roadside": 0.053 }
G    static memory 3653 MB when its ground was in, 4459 at most after that, 3957 when whole
G    let go after 4.2 s (in), 0 houses grown in that time; whole round about after 28.1 s (whole)
PEAK_RSS_KB 6454444
```

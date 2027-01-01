# Result 0101_004150_worldgen-dun2-p4_gt3 (FINAL, 01:27 UTC, by GT3)
- branch: claude/prod-worldgen-five-try36-p4 @ b772f39d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**test_every_script_loads green. test_site_kept green (16 of 16; 540 old levels walked, none with a fault).**

**test_db_mouths: 21 of 22, one red:** `[FAIL] MO3 157 mouths, each with the piece of its own place -- ["seed 2: 3 of mouth|altar_ring/delve/3/temperate/wellfolk/v6|1066194854"]`. The row allows two mouths alike in one country; seed 2 has three: altar rings of delves of tier 3 with the same people, land and variant. Most likely from "tiers go by the way from home" (99b5cd7d7): the tier is part of what a mouth looks like, and now more places of one distance share it. Read, not tried on the commit before; the suite is green on DUNGEONS' 9b3883521 (25 of 25). Of the whole test the other 21 rows are green.

**Every line, whole, of the runs that have ended:**

test_db_mouths
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO7 of 88 kinds of place 19 promise an inside, and each has its mouth into its own kind
  [PASS] F7 planted: a kind without the tag is caught
  [PASS] F7 planted: a crypt whose row says mine is caught
  [PASS] MO9 each of the fifteen stands in one of sixty countries (planted: a kind no land offers is missed) -- ["no_such_place"]
  [PASS] MO2 157 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [FAIL] MO3 157 mouths, each with the piece of its own place -- ["seed 2: 3 of mouth|altar_ring/delve/3/temperate/wellfolk/v6|1066194854"]
  [PASS] MO4 155 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] F5 planted: a mouth said to be at its forecourt only leaves him without a key at the foot of 39 stairs
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
  [PASS] MO8 1 bodies hold their mouth, each where its row says, in 20 seeds -- { "cliff_dwellings": 0.0 }
  [PASS] F8 planted: a row a metre off its hook is caught
  [PASS] MO8 a country laid out before has the entrance piece there still
  [PASS] MO8 1 kinds of 1 stand in a country, 2 in all, no piece in them, the way out leads out -- []
SUMMARY: 21/22 PASS, 1 FAIL
```

test_every_script_loads
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

PASS ES0 3759 scripts load  []
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

test_site_kept
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] KE1 rev 1: 144 plans of that playtest, 0 others: 
  [PASS] KE1 rev 2: 144 plans of that playtest, 0 others: 
  [PASS] KE2 84 plans, the largest 9954 letters in the save; not the same: []
  [PASS] KE6 rev 1: 270 levels, 0 with a fault: 
  [PASS] KE3 rev 1: the mine is that of that playtest: true (today's would be another: true); the barrow never entered is today's: true
  [PASS] KE3 it mounts; 5 of 5 rooms stand where they stood; the walk finds []
  [PASS] KE3 lock lock0 is open, the chest of L0R03 empty, of the pack of 2 that fell nobody stands again (5 stand, 5 due); open: ["lock:lock0"]
  [PASS] KE4 the save has the plan (3214 letters), and it is the one he gets
  [PASS] KE5 the catacomb entered today is the same under another planner: true
  [PASS] KE6 rev 2: 270 levels, 0 with a fault: 
  [PASS] KE3 rev 2: the mine is that of that playtest: true (today's would be another: true); the barrow never entered is today's: true
  [PASS] KE3 it mounts; 5 of 5 rooms stand where they stood; the walk finds []
  [PASS] KE3 lock lock0 is open, the chest of L0R03 empty, of the pack of 2 that fell nobody stands again (5 stand, 5 due); open: ["lock:lock0"]
  [PASS] KE4 the save has the plan (3282 letters), and it is the one he gets
  [PASS] KE5 the catacomb entered today is the same under another planner: true
  [PASS] KE7 a save of the 21st, of the 23rd, and one of the 21st saved again since are told apart
SUMMARY test_site_kept: 16 passed, 0 failed
```

test_site_presets
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

=== DUNGEONS LAID OUT BY HAND (6) ===
  [PASS] [P0a] six documents load by their ids -- []
  [PASS] [P0b] one den, two holds, two delves, one deep delve -- { "den": 1, "hold": 2, "delve": 2, "deep_delve": 1 }
  [PASS] [P0c] every one of another kind -- ["fey_hollow", "smugglers_cove", "crypt", "delve_hold", "spire", "sunken_temple"]
  [PASS] [P1:borrowed_supper] lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds -- []
  [PASS] [P1:widows_light] lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds -- []
  [PASS] [P1:house_that_counts] lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds -- []
  [PASS] [P1:last_shift] lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds -- []
  [PASS] [P1:tower_downward] lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds -- []
  [PASS] [P1:drowned_choir] lint, judge, ways, loops, puzzles, clues, boss, relic, furnishing and words, four seeds -- []
  [PASS] [P2a:borrowed_supper] every level builds and walks, every dweller stands in his own room -- []
  [PASS] [P2b:borrowed_supper] room to fight, clear height, ways wide enough, after dressing -- []
  [PASS] [P2c:borrowed_supper] the boss's room is seen from the way in -- 174 places
  [PASS] [PSb:borrowed_supper] this one is gone into level, and nobody is out of his reach -- 38366 stands (77 off the walked floor)
  [PASS] [P3a:borrowed_supper] played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded -- 2 locks, puzzle moves [2, 4], 4 rounds, 12.4 s
  [PASS] [P3b:borrowed_supper] one door from the boss back to the way in -- rooms in 4, out 1, all the way back 4
  [PASS] [P2a:widows_light] every level builds and walks, every dweller stands in his own room -- []
  [PASS] [P2b:widows_light] room to fight, clear height, ways wide enough, after dressing -- []
  [PASS] [P2c:widows_light] the boss's room is seen from the way in -- 126 places
  [PASS] [PSb:widows_light] this one is gone into level, and nobody is out of his reach -- 37536 stands (119 off the walked floor)
  [PASS] [P3a:widows_light] played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded -- 3 locks, puzzle moves [6, 4], 7 rounds, 23.7 s
  [PASS] [P3b:widows_light] one door from the boss back to the way in -- rooms in 10, out 1, all the way back 10
  [PASS] [P2a:house_that_counts] every level builds and walks, every dweller stands in his own room -- []
  [PASS] [P2b:house_that_counts] room to fight, clear height, ways wide enough, after dressing -- []
  [PASS] [P2c:house_that_counts] the boss's room is seen from the way in -- 10 places
  [PASS] [PSa:house_that_counts] one comes down into the boss's room by steps, and nobody is out of his reach -- 24 down, 53 wide, risers 4, 52 high, disc 112, 64603 stands (168 off the walked floor), 0 out of his reach 
  [PASS] [P3a:house_that_counts] played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded -- 2 locks, puzzle moves [5, 5], 5 rounds, 20.7 s
  [PASS] [P3b:house_that_counts] one door from the boss back to the way in -- rooms in 10, out 1, all the way back 10
  [PASS] [P2a:last_shift] every level builds and walks, every dweller stands in his own room -- []
  [PASS] [P2b:last_shift] room to fight, clear height, ways wide enough, after dressing -- []
  [PASS] [P2c:last_shift] the boss's room is seen from the way in -- 23 places
  [PASS] [PSa:last_shift] one comes down into the boss's room by steps, and nobody is out of his reach -- 32 down, 57 wide, risers 4, 59 high, disc 109, 66949 stands (121 off the walked floor), 0 out of his reach 
  [PASS] [P3a:last_shift] played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded -- 4 locks, puzzle moves [6, 4, 4], 8 rounds, 38.5 s
  [PASS] [P3b:last_shift] one door from the boss back to the way in -- rooms in 13, out 1, all the way back 13
  [PASS] [P2a:tower_downward] every level builds and walks, every dweller stands in his own room -- []
  [PASS] [P2b:tower_downward] room to fight, clear height, ways wide enough, after dressing -- []
  [PASS] [P2c:tower_downward] the boss's room is seen from the way in -- 40 places
  [PASS] [PSa:tower_downward] one comes down into the boss's room by steps, and nobody is out of his reach -- 32 down, 52 wide, risers 4, 44 high, disc 114, 56848 stands (128 off the walked floor), 0 out of his reach 
  [PASS] [PS-F1] a level way in is caught -- ["ENTRY_LEVEL:0 over the floor, not 24 to 40"]
  [PASS] [PS-F2] a riser of 6 is caught -- ["RISER:6>4", "STEPS_NARROW:0<48 (least height 44)", "OUT_OF_HIS_REACH:4798 of 4798, one at (420, 42, 376)"]
  [PASS] [PS-F3] a ledge nobody follows him onto is caught, and the floor it takes -- ["DISC:82<96", "OUT_OF_HIS_REACH:169 of 49600, one at (352, 33, 304)"]
  [PASS] [PS-F4] with the faults taken out it is sound again -- []
  [PASS] [P3a:tower_downward] played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded -- 3 locks, puzzle moves [5, 2, 5], 9 rounds, 53.6 s
  [PASS] [P3b:tower_downward] one door from the boss back to the way in -- rooms in 17, out 1, all the way back 17
  [PASS] [P2a:drowned_choir] every level builds and walks, every dweller stands in his own room -- []
  [PASS] [P2b:drowned_choir] room to fight, clear height, ways wide enough, after dressing -- []
  [PASS] [P2c:drowned_choir] the boss's room is seen from the way in -- 36 places
  [PASS] [PSa:drowned_choir] one comes down into the boss's room by steps, and nobody is out of his reach -- 36 down, 60 wide, risers 4, 44 high, disc 110, 55421 stands (136 off the walked floor), 0 out of his reach 
  [PASS] [P3a:drowned_choir] played from the mouth to the boss and out behind shut doors, puzzles by their own moves, then every secret, saved and loaded -- 5 locks, puzzle moves [5, 5, 5, 6], 12 rounds, 61.5 s
  [PASS] [P3b:drowned_choir] one door from the boss back to the way in -- rooms in 23, out 1, all the way back 23
  [PASS] [P4] no two are alike in plan -- nearest pair tower_downward / drowned_choir, 0.12
  [PASS] [P5a] the same record gives the same plan, on the main thread and on workers
  [PASS] [P5b] a record with no preset, or one the theme does not have, is planned as ever
  [PASS] [P8:borrowed_supper] another way round, and a thing of its own that has something to do -- 1 ways; bare_hook []
  [PASS] [P9:borrowed_supper] a journey saved before stands on the same rooms, doors and packs -- []
  [PASS] [P8:widows_light] another way round, and a thing of its own that has something to do -- 2 ways; nine_oilskins []
  [PASS] [P9:widows_light] a journey saved before stands on the same rooms, doors and packs -- []
  [PASS] [P8:house_that_counts] another way round, and a thing of its own that has something to do -- 1 ways; last_name []
  [PASS] [P9:house_that_counts] a journey saved before stands on the same rooms, doors and packs -- []
  [PASS] [P8:last_shift] another way round, and a thing of its own that has something to do -- 3 ways; third_shift_meal []
  [PASS] [P9:last_shift] a journey saved before stands on the same rooms, doors and packs -- []
  [PASS] [P8:tower_downward] another way round, and a thing of its own that has something to do -- 4 ways; last_line []
  [PASS] [P9:tower_downward] a journey saved before stands on the same rooms, doors and packs -- []
  [PASS] [P8:drowned_choir] another way round, and a thing of its own that has something to do -- 4 ways; gap_in_the_row []
  [PASS] [P9:drowned_choir] a journey saved before stands on the same rooms, doors and packs -- []
  [PASS] [P9b] a kept plan of before has the two riddles it had, and nothing of its own -- ["bellows", "tally"]
  [PASS] [F-P8a] a place without its loops has no way round
  [PASS] [F-P8b] a thing with nothing to do there is caught
  [PASS] [F-P9] a way laid in before the old ones, so that a save's doors are others, is caught
  [PASS] [P6a] eight real regions: at most one of each a world, only where it fits, the same twice, the region's own digest untouched -- 38 laid by hand, 247 generated, seen { "widows_light": 8, "last_shift": 7, "drowned_choir": 4, "house_that_counts": 7, "borrowed_supper": 7, "tower_downward": 5 }
  [PASS] [P6b] generated dungeons fill the rest -- 247 of 285
  [PASS] [P6c] sixty worlds of nine mouths: never two of one, a later site never changes an earlier one's, every one stands somewhere -- { "house_that_counts": 37, "tower_downward": 18, "widows_light": 42, "borrowed_supper": 26, "drowned_choir": 20, "last_shift": 19 }
  [PASS] [P6d] twelve worlds dealt by the way from home: the tiers drawn, no strong place in the nearer half, no two together -- 10 strong; []
  [PASS] [P6e] the far half is the deeper one, and a plan without ways is dealt as ever -- near 301 far 569
  [PASS] [P6f] planted: the sixth of twelve by the way never takes the strong place, the seventh may
  [PASS] [P7a] on no list before it is spoken of, on the list after -- 0, then 6 of 6; 6 heard
  [PASS] [P7b] people of the nearest settlement speak of it in the author's words -- 18 lines kept
  [PASS] [P7c] no em-dash in the words
  [PASS] [P7d] what he has heard of is kept with the save
  [PASS] [P7e] every relic opens play through a hook that exists -- ["The Lender\'s Spoon: feeds", "The Widow\'s Lens: lantern", "The Founder\'s Signet: quiets 0.35", "The Shift-Whistle of Karrow: grapnel", "The Unread Page: key_ring", "The Cantor\'s Bell: quiets 0.30"]
  [PASS] [P7g] its own name, rooms, stairs, moment and way out are said -- []
  [PASS] [P7f] no generated dungeon gives a relic made for one of these
  [PASS] [F1] two rooms in one place are caught
  [PASS] [F2] a key behind its own door is caught
  [PASS] [F3] a pack with one door is caught
  [PASS] [F4] a main way too narrow to fight in is caught
  [PASS] [F5] no way out after the boss is caught
  [PASS] [F6] the wrong boss is caught
  [PASS] [F7] a puzzle that cannot be solved is caught
  [PASS] [F8] a hidden door with no clue is caught
  [PASS] [F9] one plan twice reads as alike
  [PASS] [F10] a mouth of the wrong kind or depth never takes it
  [PASS] [F13] two notes on one spot are caught
  [PASS] [F11] a secret nobody can find is caught by the play
  [PASS] [F12] a view walled up is caught
SUMMARY: 94/94 PASS, 0 FAIL, 370.3 s
```

zz_dun
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

DUN old_empire:1:5 home hub n 36 | 762:t1 1008:t1 1046:t1 1424:t1(borrowed_supper, site t1) 1434:t1 1452:t2 1463:t1 1577:t2 1827:t1 1998:t1 2081:t1 2309:t2 2373:t1 2399:t2 2581:t2 2770:t2 2953:t2(widows_light, site t2) 2992:t2 3075:t2 3220:t2 3276:t3(last_shift, site t3) 3516:t3 3518:t3 4097:t3 4146:t3 4256:t3 4278:t3 4384:t3 4902:t3 4934:t3 5066:t2(house_that_counts, site t3) 5159:t3 5170:t3 5237:t3 5366:t3 6016:t3
DUN old_empire:2:5 home hub n 40 | 829:t1 1012:t1 1202:t2(house_that_counts, site t1) 1282:t1 1371:t2(widows_light, site t1) 1387:t1 1451:t1 1506:t2 1895:t1 2249:t3(last_shift, site t2) 2281:t2 2701:t1 2745:t1(borrowed_supper, site t2) 2883:t1 3310:t1 3312:t2 3455:t3 3567:t3 3851:t2 4065:t3 4285:t2 4357:t3 4371:t2 4403:t3 4480:t3 4518:t2 4585:t3 4696:t3 4947:t3 4991:t3 5653:t3 5831:t3 5874:t3 5921:t3 6442:t3 6802:t3 7079:t3 7211:t3 7614:t3 7953:t3
DUN old_empire:5:5 home hub n 40 | 485:t1 745:t1 850:t1 1130:t1 1187:t1 1237:t1 1481:t1 1911:t1 2051:t1 2146:t2(house_that_counts, site t1) 2459:t1 2590:t1 2979:t1 3184:t1 3252:t2 3318:t1(borrowed_supper, site t2) 3554:t2 3823:t2 3848:t2 3875:t3 3944:t2 4141:t3 4225:t2 4253:t2 4758:t2(widows_light, site t3) 4984:t2 5477:t3 5538:t2 5880:t3 6168:t2 6588:t3 6600:t3 6758:t3 7034:t3 7127:t3 7784:t3 8027:t3(last_shift, site t3) 8940:t3 9492:t3 10588:t3
DUN old_empire:4:5 home hub n 40 | 781:t1 1016:t1 1111:t1 1114:t1 1299:t1 1320:t1 2507:t1 2547:t1(borrowed_supper, site t1) 2873:t2 3094:t1 3365:t1 3586:t2 3629:t1 3799:t1 3911:t2(house_that_counts, site t2) 4084:t2 4280:t3(last_shift, site t2) 4331:t2 4472:t2 4499:t3 4571:t3 4575:t2 4773:t2 4837:t3 4858:t2(widows_light, site t3) 4882:t3 4937:t4(tower_downward, site t2) 5016:t3 5337:t3 5609:t3 5939:t3 6240:t5(drowned_choir, site t3) 6272:t3 6581:t3 6730:t3 7251:t3 7317:t3 7321:t3 8127:t3 9399:t3
  UP no 32 at 6240 m: sunken_temple t5 among [3, 3, 3, 3] PRESET drowned_choir site t3
DUN old_empire:5:5 home hub n 40 | 485:t1 745:t1 850:t1 1130:t1 1187:t1 1237:t1 1481:t1 1911:t1 2051:t1 2146:t2(house_that_counts, site t1) 2459:t1 2590:t1 2979:t1 3184:t1 3252:t2 3318:t1(borrowed_supper, site t2) 3554:t2 3823:t2 3848:t2 3875:t3 3944:t2 4141:t3 4225:t2 4253:t2 4758:t2(widows_light, site t3) 4984:t2 5477:t3 5538:t2 5880:t3 6168:t2 6588:t3 6600:t3 6758:t3 7034:t3 7127:t3 7784:t3 8027:t3(last_shift, site t3) 8940:t3 9492:t3 10588:t3
DUN old_empire:6:5 home hub n 39 | 1038:t1 2150:t1 2160:t1 2775:t1 2830:t1 3073:t1 3540:t1 3636:t1 4025:t1 4299:t1 4315:t1 4433:t2 4480:t2 4526:t3(last_shift, site t2) 4529:t2 4571:t2 4573:t1 4695:t1(borrowed_supper, site t2) 4873:t2 5242:t2 5264:t2 5309:t2 5335:t3 5593:t3 5671:t2 5823:t3 6025:t2 6122:t3 7057:t2(widows_light, site t2) 7080:t2 7258:t3 7444:t2 7488:t3 7763:t3 7826:t3 8326:t3 8664:t3 8792:t3 8952:t3
DUN old_empire:7:5 home hub n 35 | 532:t1 647:t1 862:t1 1725:t1 1776:t2(house_that_counts, site t1) 2242:t1 2293:t1 2511:t1 2671:t1 2792:t2 2961:t2 3138:t1 3180:t1 3312:t3(last_shift, site t2) 3413:t1 3496:t1 3531:t2 3628:t2 3809:t2 3842:t2 3856:t2 3868:t2 3905:t2 3929:t2 4124:t3 4163:t3 4306:t3 4956:t3 5007:t3 5291:t2(widows_light, site t3) 5365:t3 5412:t3 5775:t3 6253:t3 6446:t3
  UP no 14 at 3312 m: delve_hold t3 among [1, 1, 1, 1] PRESET last_shift site t2
DUN old_empire:8:5 home hub n 39 | 398:t1 702:t1(borrowed_supper, site t1) 904:t1 943:t1 943:t1 1232:t2(widows_light, site t1) 1556:t1 1726:t1 2206:t1 2230:t2 2518:t1 2658:t2 2831:t1 2897:t2 3011:t2(house_that_counts, site t2) 3140:t1 3228:t2 3280:t3(last_shift, site t2) 3798:t2 4368:t2 4486:t2 4653:t2 4900:t2 4914:t2 5079:t2 5206:t3 5479:t3 5616:t2 5806:t2 6310:t2 6350:t2 6532:t3 7158:t3 7399:t5(drowned_choir, site t3) 8124:t3 8680:t3 8776:t3 8787:t3 9637:t3
  UP no 34 at 7399 m: sunken_temple t5 among [3, 3, 3, 3] PRESET drowned_choir site t3
DUN old_empire:9:5 home hub n 40 | 1737:t1 2772:t1 2852:t1 3053:t1 3222:t1 3300:t1 3534:t1 3608:t1 3740:t2 3905:t1 4034:t1 4105:t1 4126:t1 4173:t1 4313:t2 4407:t1(borrowed_supper, site t2) 4537:t2 4636:t2 4660:t2 4688:t2 4696:t2 4709:t3 4742:t2(widows_light, site t3) 5078:t2 5232:t3 5540:t3 5756:t2 5807:t3(last_shift, site t2) 5838:t2 5875:t3 6144:t3 6188:t3 6209:t3 6228:t3 6907:t3 7101:t3 7355:t3 8408:t3 8543:t3 9648:t3
DUN old_empire:10:5 home hub n 40 | 777:t1 1099:t1 1295:t1 1606:t1 1732:t1 3309:t1 3594:t1 3614:t1 3845:t1 3900:t1 3930:t1 3951:t3(last_shift, site t2) 4067:t1 4225:t1 4425:t2 4426:t2 4621:t1 4701:t2 4711:t1 4768:t2 4791:t2 4874:t2 4991:t3 5012:t2 5166:t3 5541:t4(tower_downward, site t3) 5580:t2 5581:t2 5892:t3 6541:t2 6673:t2 6704:t2 6988:t2 7068:t2 7615:t2(widows_light, site t3) 7825:t3 8533:t3 8717:t3 9516:t3 9606:t3
  UP no 12 at 3951 m: delve_hold t3 among [1, 1, 1, 1] PRESET last_shift site t2
  UP no 26 at 5541 m: spire t4 among [2, 2, 2, 3] PRESET tower_downward site t3
DUN old_empire:11:5 home hub n 37 | 1285:t1(borrowed_supper, site t1) 1356:t1 1692:t1 2130:t1 2250:t2(widows_light, site t1) 2253:t1 2424:t1 2614:t1 2896:t1 3218:t1 3371:t1 3623:t1 3679:t2 3752:t1 3836:t1 3964:t2 4017:t2 4058:t2 4138:t2 4149:t3(last_shift, site t2) 4213:t2 4455:t2 4507:t2 4606:t2 4634:t2 4647:t3 4787:t2 4796:t3 5224:t3 5241:t3 5474:t2(house_that_counts, site t3) 6407:t3 6954:t3 7090:t3 9205:t3 10421:t3 11299:t3
DUN old_empire:12:5 home hub n 40 | 831:t1 1003:t1 1101:t1 1196:t1 2085:t1 2144:t1 2472:t1 2807:t1 2825:t1 2966:t1 3046:t2 3227:t2 3253:t1 3275:t1(borrowed_supper, site t1) 3292:t1 3418:t2 3794:t2 3821:t2 4037:t2 4119:t2 4208:t2(widows_light, site t2) 4220:t4(tower_downward, site t2) 4484:t3 4540:t2 4564:t3 4649:t2(house_that_counts, site t2) 4728:t3 4768:t2 4827:t3 5933:t3 6541:t2 6814:t3 7215:t3 7300:t3(last_shift, site t3) 7491:t3 7719:t3 8794:t3 8990:t3 9961:t3 10448:t3
  UP no 22 at 4220 m: spire t4 among [2, 2, 2, 3] PRESET tower_downward site t2
DUN free_cities:1:5 home hub n 40 | 1058:t1 1071:t1 1121:t1 1217:t1 1581:t1 1675:t1(borrowed_supper, site t1) 1958:t2 2289:t1 2298:t2 2403:t1 2505:t2(house_that_counts, site t1) 2594:t1 2637:t2 2689:t1 2692:t2 2807:t2 2825:t2 3140:t2 3239:t2 3471:t2 3586:t2(widows_light, site t2) 3650:t2 3695:t3 3699:t3 4077:t3 4264:t3 4632:t3 4729:t3 4867:t3(last_shift, site t3) 5095:t5(drowned_choir, site t3) 5393:t3 5496:t3 6101:t3 6369:t3 6636:t3 7050:t3 7168:t3 9367:t3 10266:t3 10459:t3
  UP no 30 at 5095 m: sunken_temple t5 among [3, 3, 3, 3] PRESET drowned_choir site t3
DUN free_cities:2:5 home hub n 40 | 672:t1 707:t1 1162:t1 1163:t1 1229:t1(borrowed_supper, site t1) 1265:t1 1356:t1 1400:t2 1499:t1 1680:t2 1717:t2 2180:t1 2533:t2 2766:t1 2829:t1 2983:t2 3300:t3 3388:t3 3769:t2 4131:t3 4146:t2(widows_light, site t2) 4211:t3 4323:t2 4464:t3 4503:t3 4563:t2 4644:t3 4831:t3 4842:t5(drowned_choir, site t3) 5111:t3 5179:t3 5219:t3 5528:t3 5689:t3(last_shift, site t3) 5745:t3 5938:t3 5991:t3 6554:t3 6883:t3 7433:t3
  UP no 29 at 4842 m: sunken_temple t5 among [3, 3, 3, 3] PRESET drowned_choir site t3
DUN free_cities:5:5 home hub n 40 | 583:t1 589:t2(widows_light, site t1) 636:t1 696:t1 944:t1 1140:t1 1345:t1 1465:t1 2178:t1 2488:t1 2782:t1 3122:t1 3172:t1 3202:t1 3336:t1(borrowed_supper, site t2) 3390:t2 3650:t2 4051:t2 4137:t2 4240:t2(house_that_counts, site t3) 4314:t2 4375:t3 4412:t2 4428:t2 4586:t3 4827:t2 5631:t3 6017:t2 6749:t3(last_shift, site t3) 6848:t2 7500:t3 7624:t3 7676:t3 7782:t3 8597:t3 8773:t3 9701:t3 10349:t3 10879:t3 11944:t3
DUN frontier_colonies:1:5 home hub n 40 | 661:t1 1311:t2(widows_light, site t1) 1787:t1 1970:t1 2012:t1 2306:t1 2569:t1 2596:t1 2668:t1 2736:t1 2851:t1 2869:t2 2883:t1 3286:t1(borrowed_supper, site t2) 3542:t2 3647:t1 3695:t3(last_shift, site t2) 3718:t1 3797:t2 4072:t1 4193:t1 4264:t2 4338:t2 4471:t1 4665:t2 4858:t2 5094:t2 5404:t2 5422:t2 5555:t2 5607:t2 5757:t2 6235:t2 6518:t2 6564:t2 6598:t2 6756:t3 6822:t3 7431:t3 7928:t2
DUN frontier_colonies:2:5 home hub n 35 | 1016:t1 1123:t1 1179:t1 1425:t1 1438:t1(borrowed_supper, site t1) 1469:t2(house_that_counts, site t1) 1495:t1 1567:t1 1589:t1 1690:t1 2157:t2 2280:t2 2676:t1 2682:t1 2716:t2 2903:t2 2968:t2(widows_light, site t1) 2974:t2 3036:t1 3151:t2 3743:t2 3853:t3 3896:t3 4052:t3 4137:t2 4168:t3 4214:t2 4221:t2 4823:t3 4970:t2 5353:t2 5407:t3 5948:t2 6141:t3 6988:t3
DUN frontier_colonies:5:5 home hub n 38 | 513:t1 939:t1 949:t1 1011:t1(borrowed_supper, site t1) 1639:t1 2145:t1 2446:t1 2448:t1 2527:t1 2807:t1 2851:t1 2981:t1 3056:t1 3172:t1 3178:t1 3228:t1 3228:t1 3269:t1 3308:t1 3403:t1 3438:t1 3508:t1 3538:t1 3562:t2 3586:t1 3659:t1 3702:t2 3902:t2 4026:t2 4195:t2 4279:t2 4291:t2 4802:t2 4969:t2 5172:t3 5371:t2 5375:t2 5733:t3
DUN dark_age:1:5 home hub n 40 | 1054:t1 1234:t1 1272:t1 2030:t1 2173:t1 2184:t1 2267:t2 2321:t1 2348:t2 2502:t1 2575:t1 2902:t1 2958:t2 3273:t1 3457:t2 3566:t2 3980:t2 4034:t2 4036:t2 4046:t2 4085:t2 4320:t2 4523:t3 4682:t3 4820:t3 4963:t3(last_shift, site t3) 5107:t3 5648:t3 5765:t3 6104:t3 6278:t3 6380:t3 6835:t3 7143:t4(tower_downward, site t3) 7676:t3 7766:t3 7898:t3 8642:t3 10155:t3 11063:t3
DUN dark_age:2:5 home hub n 40 | 633:t1 890:t1 942:t2(house_that_counts, site t1) 1058:t1 1135:t1 1234:t1 1345:t1 1540:t2 1577:t2(widows_light, site t1) 1579:t2 1676:t2 1678:t1 1702:t2 2094:t1 2624:t1 2769:t2 2907:t3 3175:t3 3226:t2 3515:t3 3761:t3(last_shift, site t2) 3768:t3 4082:t2 4228:t3 4389:t3 4525:t2 4598:t3 4681:t3 4909:t3 4922:t3 4931:t3 5143:t3 5151:t3 5426:t3 5706:t3 5716:t3 5871:t3 6117:t3 6164:t3 6648:t3
DUN dark_age:5:5 home hub n 37 | 581:t1 701:t1 709:t1 924:t1 962:t2(widows_light, site t1) 986:t1 1188:t1 1351:t1 1408:t1 1988:t1 2052:t1 2176:t1 2245:t1 2275:t2(house_that_counts, site t1) 2434:t2 2544:t2 2627:t2 2704:t2 2927:t2 3160:t3 3271:t2 3303:t3 3342:t2 3592:t2 3596:t3 3599:t2 3683:t3 3873:t2 4033:t4(tower_downward, site t3) 4682:t2 4725:t3 4777:t3 5205:t3 5244:t3 5558:t3 6095:t3 6272:t3
DUN shattered_provinces:1:5 home hub n 38 | 624:t1 777:t1 850:t1 1075:t1 1453:t1 1472:t2 1698:t1 1748:t2 1829:t1 2341:t1 2745:t1 2842:t2 3285:t1 3335:t2(house_that_counts, site t2) 3399:t2 3510:t2 3707:t2 3717:t2 3729:t2 3846:t2 3884:t2 3940:t3 4177:t3 4270:t3 4298:t3 4380:t3(last_shift, site t3) 4468:t3 4934:t3 4974:t3 4975:t2(widows_light, site t3) 5434:t3 5547:t3 6003:t3 6167:t3 6293:t3 6715:t3 7177:t3 8064:t3
DUN shattered_provinces:2:5 home hub n 40 | 699:t1 784:t1 992:t1 1140:t1(borrowed_supper, site t1) 1220:t1 1476:t1 1697:t1 1804:t2 1863:t1 2132:t2 2318:t3(last_shift, site t2) 2415:t1 2953:t2 3599:t1 3646:t2(widows_light, site t1) 3701:t2 3708:t3 3721:t3 3818:t2 4186:t3 4319:t2 4418:t3 4529:t2 4540:t3 4754:t3 4780:t2 4920:t2(house_that_counts, site t3) 5136:t3 5487:t3 5910:t3 6229:t3 6419:t3 6424:t3 6892:t3 7223:t3 7264:t3 7276:t3 7419:t3 7459:t3 7533:t3
DUN shattered_provinces:5:5 home hub n 40 | 452:t2(widows_light, site t1) 586:t1 724:t1 845:t1 1313:t1 1671:t1 1684:t1 1812:t1 2141:t1 3009:t1 3070:t1 3855:t1 4112:t1 4125:t1(borrowed_supper, site t1) 4508:t2 4542:t2 4651:t2 4727:t2 5005:t2 5036:t3 5464:t2 5485:t3 5563:t2 5612:t2 5828:t3 5867:t2 6017:t3 6024:t2 6069:t4(tower_downward, site t3) 6263:t2 6322:t3 6517:t3 6612:t3 6712:t5(drowned_choir, site t3) 7081:t3 7564:t3 7600:t3 7932:t3(last_shift, site t3) 8857:t3 9244:t3
  UP no 34 at 6712 m: sunken_temple t5 among [3, 3, 3, 3] PRESET drowned_choir site t3
TOTAL { "sites": 934, "up": 9, "up_near": 0, "preset_up": 9, "journeys": 24, "row": 0 }
```

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_mouths | **red** | 847 | 3.4 | 2 |
| test_every_script_loads | PASS | 137 | 3.0 | 2 |
| test_site_kept | PASS | 1852 | 3.8 | 2 |
| test_site_presets | PASS | 409 | 4.3 | 2 |
| zz_dun | PASS | 562 | 3.7 | 2 |

test_db_mouths:
```
  [FAIL] MO3 157 mouths, each with the piece of its own place -- ["seed 2: 3 of mouth|altar_ring/delve/3/temperate/wellfolk/v6|1066194854"]
SUMMARY: 21/22 PASS, 1 FAIL
```

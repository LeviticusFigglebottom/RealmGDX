# Result 1224_023000_dungeons-db-hands (closed, by GT8): the open parts are replaced by 1224_173611_dungeons-db-hands2
- branch: claude/cloud-db-hands@065849e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_pure | 1 | 761 | 0 | 0 |
| byhand_s12_ | 1 | 368 | 0 | 0 |
| near_things | 0 | 84 | 0 | 0 |
| test_db_bots | 1 | 1317 | 0 | 0 |
| test_site_closed | 0 | 1075 | 0 | 0 |

**byhand_pure** (rc=1, 761 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH1 2617 tangles, every one has a way on -- ["s12_site_2 pz2 star_dials: a way of 0 steps ends unsolved in "]
SUMMARY: 21/22 PASS, 1 FAIL
```

**byhand_s12_** (rc=1, 368 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH1 337 tangles, every one has a way on -- ["s12_site_2 pz2 star_dials: a way of 0 steps ends unsolved in "]
    ended stuck; puzzle not solved by its own way: L5 pz2 star_dials
      refused: L5 key:lock0 (the_mechanism_holds_it) from L5R02
      not seen: L5 L5R01 (boss)
      lock lock0 kind=seal open=false key=false
      levels seen [0, 1, 2, 3, 4, 5]; reached points ["set_piece:L0R04", "trap:trap0"]
      at level 0: grid rooms ["L0R01", "L0R04", "L0R00", "L0R02", "L0R03"]; peeked []; reached links ["K00", "K01", "K06"]; links ["K00->{  }", "K01->{ &\"level\": 1, &\"room\": \"L1R00\", &\"link\": \"K01\" }", "K06->{  }"]
      plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
  [FAIL] PH6 s12_site_2 spire: 2 puzzles, 15 rooms, 6 min -- ["pz2 star_dials L5 L5R02", "lock lock0", "never in L5R01"] ["puzzle not solved by its own way: L5 pz2 star_dials"] (57418 ms)
SUMMARY: 22/24 PASS, 2 FAIL
```

**near_things** (rc=0, 84 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**test_db_bots** (rc=1, 1317 s)
```
  [FAIL] BT3 the sample keeps to the bands -- [{ &"band": "B1", &"site_id": "bot_catacomb_hold_t1_s11_steady", &"what": "steady did not clear a tier-1 sample (gave_up)" }]
SUMMARY: 23/24 PASS, 1 FAIL (1248405 ms)
(tail)
| cave | hold | 1 | novice | yes | 4.5 | 3 | 0 | 6/3 | 0 (0) | 21/8 | 1 | 0/0/1 of 1 | yes/yes | 2 + 10 | 0 |
| cave | hold | 1 | steady | yes | 5.1 | 0 | 0 | 7/3 | 0 (0) | 11/10 | 1 | 2/0/0 of 2 | yes/yes | 0 + 11 | 0 |
| cave | hold | 1 | expert | yes | 5.5 | 0 | 0 | 4/3 | 0 (0) | 15/10 | 1 | 2/0/0 of 2 | yes/yes | 0 + 11 | 0 |
  fault: unfair catacomb/hold/steady: steady could not clear it (gave_up, 4 deaths)
  [PASS] BT4 every run's progress is the save's own (over the CommandBus) -- []
  [PASS] BT5 the same sample, seed and skill play the same run -- []
  [PASS] BT6 every delve setting is a parameter the bots read (4)
SUMMARY: 23/24 PASS, 1 FAIL (1248405 ms)
```

**test_site_closed** (rc=0, 1075 s)
```
PASS lines: 3
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] CL1 17 levels of the hand-made places; open: 
  [PASS] CL2 108 levels of the kinds; open: 
  [PASS] CL3 planted: of a voxel out of the floor, one out of the roof beside a shaft and one above it 2 are found (2 wanted)
SUMMARY: 3/3 PASS, 0 FAIL
```

byhand_pure with REALM_PZ_PURE=1, every other part by hand with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY, a process each.

**byhand_pure PH1 is red (21 of 22):** "2617 tangles, every one has a way on -- s12_site_2 pz2 star_dials: a way of 0 steps ends unsolved". On d19d4c80, the PC's own commit, the same part is green on this box (21 of 21, RES_1223_194935), so it comes with DB's half or with next6: most likely the star_dials riddle of s12_site_2 counts as having nothing left to do while it is not solved. That last is a guess from the line, not traced. (byhand_s12_, which plays that place by keys, is still to come.)

**byhand_s12_ shows it in play: s12_site_2, a spire, cannot be finished.** The player with keys only never solves star_dials on level 5 (L5R02), so lock0 stays shut and L5R01 is never seen. PH1 names the same riddle with "a way of 0 steps". On d19d4c80 seed 12 is 23 of 23.

**test_db_bots BT3 is red (23 of 24): the steady bot gives up on a tier-1 catacomb** (bot_catacomb_hold_t1_s11_steady: 4 deaths, the boss reached and not slain; the novice gives up too, the expert clears it). On d19d4c80 the same place is cleared by all three (0, 1 and 0 deaths). BT5 is green, so it is no chance. Not traced: the place itself is another one here (two puzzles instead of one), so it may be the layout, the boss, or next6.


# Result 1224_023000_dungeons-db-hands (part, 17 to come, 02:55 UTC, by GT8)
- branch: claude/cloud-db-hands@065849e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_pure | 1 | 761 | 0 | 0 |
| byhand_s12_ | 1 | 368 | 0 | 0 |
| near_things | 0 | 84 | 0 | 0 |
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


# Result 0101_113752_worldgen-x2-p4_gt8 (FINAL, 11:50 UTC, by GT8)
- branch: claude/prod-worldgen-five@7ed3198a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths | PASS | 0 | 320 | 0 | 0 |
| test_settlement_tiers | PASS | 0 | 478 | 0 | 0 |
| test_street_net | PASS | 0 | 151 | 0 | 0 |

**test_db_mouths** (rc=0, 320 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO7 of 88 kinds of place 19 promise an inside, and each has its mouth into its own kind
  [PASS] F7 planted: a kind without the tag is caught
  [PASS] F7 planted: a crypt whose row says mine is caught
  [PASS] MO9 each of the fifteen stands in one of sixty countries (planted: a kind no land offers is missed) -- ["no_such_place"]
  [PASS] MO2 48 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [PASS] MO3 48 mouths, each with the piece of its own place
  [PASS] MO4 48 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] F5 planted: a mouth said to be at its forecourt only leaves him without a key at the foot of 12 stairs
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
  [PASS] MO10 hers is a roost laid out for her, no older one and no other kind
  [PASS] MO10 the land about her mouth: { "burnt_tree": 18, "burnt_snag": 9, "herd_bones": 7, "burnt_fence": 4 }, the same at every visit -- []
  [PASS] MO10 planted: where all is water nothing stands
  [PASS] MO8 1 bodies hold their mouth, each where its row says, in 20 seeds -- { "cliff_dwellings": 0.0 }
  [PASS] F8 planted: a row a metre off its hook is caught
  [PASS] MO8 a country laid out before has the entrance piece there still
  [PASS] MO8 1 kinds of 1 stand in a country, 1 in all, no piece in them, the way out leads out -- []
SUMMARY: 25/25 PASS, 0 FAIL
```

**test_settlement_tiers** (rc=0, 478 s)
```
SUMMARY 22/22 (433547 ms)
```

**test_street_net** (rc=0, 151 s)
```
```

**Taken by GT8, 11:39 UTC: test_street_net, test_settlement_tiers, test_db_mouths.** What is not named here is free.


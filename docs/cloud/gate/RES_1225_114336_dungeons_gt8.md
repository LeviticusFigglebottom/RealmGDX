# Result 1225_114336_dungeons_gt8 (part, 3 to come, 11:56 UTC, by GT8)
- branch: claude/prod-mouths-ten@1af306a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths | PASS | 0 | 166 | 0 | 0 |

**test_db_mouths** (rc=0, 166 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
  [PASS] MO1 27 pieces in their later look stand on the ground of their row
  [PASS] F1 planted: a later look a metre and a half wider than its row is caught
  [PASS] F1 planted: a row one voxel out is caught
  [PASS] MO2 48 mouths know what lies below them
  [PASS] F2 planted: a mouth of another kind than its dungeon is caught
  [PASS] MO3 48 mouths, each with the piece of its own place
  [PASS] MO4 48 ways in are walked from the mouth to the foot of the stair
  [PASS] F3 planted: land left uncut over a stair is caught
  [PASS] F4 planted: a stair with its floor out is caught
  [PASS] MO5 the prompt is at the mouth and at the foot of the stair, not on the road
  [PASS] MO6 9 states of a place, each seen at its mouth
  [PASS] F6 planted: a crate in the way in, and a thing nobody has drawn, are caught
  [PASS] MO6 they change with the place, and are taken down when he is far -- [0, 2, 4, 4], wanted [0, 2, 4, 4], left 0
SUMMARY: 15/15 PASS, 0 FAIL
```

**Taken by GT8, 11:46 UTC: test_mouth_pads, test_db_mouths.** What is not named here is not mine.

test_mouths_walked was not asked for on this sha; it runs with SEED=2 and SEED=3, REALM_COUNTRY=3, because on a2b317d6 the key picked no mouth at all (RES_1225_110636_dungeons_gt8).


# Result 1225_082327_dungeons_gt8 (part, 9 to come, 08:35 UTC, by GT8)
- branch: claude/prod-mouths@f4b4cae0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_mouths | PASS | 0 | 259 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 145 | 0 | 0 |

**test_db_mouths** (rc=0, 259 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 the table has every entrance, size, tier and variant (34 ids)
  [PASS] MO1 and is of today's pieces, whatever land and people they stand among (else run tools/bake_mouths.gd)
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
SUMMARY: 13/13 PASS, 0 FAIL
```

**test_every_script_loads** (rc=0, 145 s)
```
```

**Taken by GT8 whole, 08:25 UTC, before everything else on this box: test_db_mouths_walk, test_db_mouths, test_every_script_loads, test_site_dungeon_entrance (in parts by --id), test_region_entrances, then test_country_kept seeds 1, 2, 3.**
test_site_dungeon_entrance runs in four parts by --id, all 34 entrances whole (its own seeds and walks).


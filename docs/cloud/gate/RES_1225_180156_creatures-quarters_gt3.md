# Result 1225_180156_creatures-quarters_gt3 (final, 18:34 UTC, by GT3)
- branch: claude/prod-creatures-quarters @ e6f3c75fa; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_quarter_beasts, 4 rows red, and 652 times one SCRIPT ERROR under them:** `Invalid access to property or key 'rot'`, SettlementPlanner.own_half (settlement_planner.gd:483), asked by settlement_animals.gd:673 (_fit) from the test's own plan (test_quarter_beasts.gd:81): the houses the test makes have no `rot`. Where _fit breaks off, no beast is put: that is most likely QB1's "no horse in the posting_yard, no cow in the farmyard, no mule in the market_green". Give the test's houses a `rot`, or ask it with a default there, before QB4, QB5 (no bird went up, 0.0 m) and QB7 are judged.
- `[FAIL] QB1 each quarter has the beasts of its reason (planted: noble quarters have none) -- ["no horse in the posting_yard", "no cow in the farmyard", "no mule in the market_green"] { "fold": { "sheep": 8, "dog": 1 }, "farmyard": { "goose": 4, "dog": 1 }, "posting_yard": { "mule": 1 }, "landing": { "wild_gull": 5, "cat": 1 }, "market_green": { "dog": 1 } }`
- `[FAIL] QB4 out on the grass by day, in the fold by night, on foot between (planted: shut in by houses they stay in) -- ["home: 8 of 8 there after 57 s, longest step 1.72, 0 steps in walls, 6569 on foot"]`
- `[FAIL] QB7 the flock is led to the water -- [{ "id": "tv/q_fold_sheep/0", "rule": "q_fold_sheep", "species": "sheep", "n": 8, "coats": ["cream", "grey", "cream", "cream", "grey", "cream", "black"], "at": (32.5, 27.2), "radius_m": 2.9, "habit": "pen_flock", "ring": true, "avoid": [(31.5, 27.9, 0.5), (35.1, 26.0, 1.0), (29.5, 23.5, 1.6)], "house": "tv_q0_b1", "day": { "out": ["06:30", "18:30"], "at": (65.74644, 30.55579), "radius_m": 6.5, "way": [(35.3, 30.75), (35.3, 30.75), (61.19653, 30.58481)] } }]`
- `[FAIL] QB5 birds go up from him, come down again, and roost elsewhere (planted: with him far off none went up) -- 0, up 0.0 m, down true, gone true`

**test_creatures, 930 of 932:** `FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]`; `BAKED :: 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)`.

**test_creature_voices stands still after "the cockerel is heard as his crow begins":** `Invalid access to property or key 'pos' on a base object of type 'Nil'`, test_creature_voices.gd:174: `wild.nearest("deer", Vector3.ZERO)` finds no deer. All rows before it pass; GT3 stopped the run after 8 minutes.

1 pass, 3 not; SCRIPT ERROR lines 653; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creature_voices | **red** | 481 | 4.7 | 2 |
| test_creatures | **red** | 86 | 3.1 | 2 |
| test_quarter_beasts | **red** | 135 | 3.2 | 1 |
| test_settlement_animals | PASS | 108 | 3.1 | 2 |

test_creature_voices:
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
```

test_creatures:
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
```

test_quarter_beasts:
```
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'rot' on a base object of type 'Dictionary'.
```

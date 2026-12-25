# Result 1225_192733_creatures-quarters4_gt4 (final)
- branch: claude/prod-creatures-quarters; run on 00604ba0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 5 not green; SCRIPT ERROR 964

**test_creatures, 930 of 932:** FLOOR: the goose's head is 42.2 mm in the ground when she pecks (the row was red on earlier heads too, see RES_1225_180156 and RES_1225_184316 of GT3; "a slimmer goose" of 00604ba0 is the newest change to her). BAKED: five shipped bodies are stale: goose, mammoth, mammoth_young, pony, pony+pit_harness; they want `tools/creatures/bake_creatures.gd` run again.

**test_quarter_beasts: 14 times one SCRIPT ERROR, and 2 rows red.**
- **The error is the game's:** `SettlementAnimals._turns` (settlement_animals.gd:369) sorts by `a[3]`, but for a place without quarters it appends `[0, ri, [{}]]`, three parts and no fourth (the entries of quarters have `out.size()` as their fourth). So every plan of a place without quarters whose rules are two or more meets it, and the order of its rules is not the one meant. Cure: append `[0, ri, [{}], out.size()]` there too.
- **QB7** "the flock is led to the water": the made village's flock has a `day` with `out`, `at` and `way`, and nothing about water. Among the twelve hamlets of QB8 one is led to water.
- **QB5** birds: 0 went up from him, up 0.0 m; "come down" and "gone" are true.
Both rows were red on the earlier heads too (GT3's RES_1225_180156); QB1 and QB4, red there, are green now.

**test_settlement_animals: every row passes (exit 0), but the same SCRIPT ERROR of `_turns` stands in its log 810 times** (settlement_animals.gd:369, places without quarters). One cure for both suites; the rows here do not see the fault.
**test_biome_fauna: the same again,** all rows pass, 94 times the error of `_turns`.
**test_yard_animals: the same again,** all rows pass, 46 times the error of `_turns`.
test_creature_voices: not run here, replaced by 1225_201030_creatures-quarters6.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_creatures | - | RED (exit 2) | 88 | 3.1 | 0 | - | 00604ba0 |
| test_quarter_beasts | - | RED (exit 1) | 154 | 3.2 | 14 | - | 00604ba0 |
| test_settlement_animals | - | exit 0, but 810 SCRIPT ERROR | 95 | 3.1 | 810 | - | 00604ba0 |
| test_biome_fauna | - | exit 0, but 94 SCRIPT ERROR | 153 | 3.9 | 94 | 9 | 00604ba0 |
| test_yard_animals | - | exit 0, but 46 SCRIPT ERROR | 148 | 4.2 | 46 | 1417 | 00604ba0 |

test_creatures, the failing lines:
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -42.2 mm ["peck: head 42 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+pit_harness"] (run tools/creatures/bake_creatures.gd)
SUMMARY 930/932
```

test_quarter_beasts, the failing lines:
```
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
  [FAIL] QB7 the flock is led to the water -- [{ "id": "tv/q_fold_sheep/0", "rule": "q_fold_sheep", "species": "sheep", "n": 6, "coats": ["cream", "grey", "cream", "cream", "grey", "cream", "black"], "at": (32.5, 27.2), "radius_m": 2.9, "habit": "pen_flock", "ring": true, "avoid": [(31.5, 27.9, 0.5), (35.1, 26.0, 1.0), (29.5, 23.5, 1.6)], "house": "tv_q0_b1", "day": { "out": ["06:30", "18:30"], "at": (41.66019, 59.33531), "radius_m": 6.5, "way": [(35.3, 30.75), (35.3, 30.75), (40.67199, 54.89392)] } }]
  [FAIL] QB5 birds go up from him, come down again, and roost elsewhere (planted: with him far off none went up) -- 0, up 0.0 m, down true, gone true
```

test_settlement_animals, the failing lines:
```
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
```

test_biome_fauna, the failing lines:
```
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
```

test_yard_animals, the failing lines:
```
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
SCRIPT ERROR: Out of bounds get index '3' (on base: 'Array')
```

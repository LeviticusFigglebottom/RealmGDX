# Result 1225_184316_creatures-lands_gt3 (final, 19:11 UTC, by GT3)
- branch: claude/prod-creatures-quarters @ eea259418; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_creature_voices, test_creatures: as on e6f3c75fa** (the goose 126 mm in the ground; stale: see the rows; creature_voices stands still at its deer, GT3 stopped it).
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
          at: _run (res://creatures/tests/test_creature_voices.gd:174)
          GDScript backtrace (most recent call first):

**test_yard_animals, one red:** `LEVEL :: and so has nearly every wild one (steep banks leave a few no choice) - 0 of 0 across a step`: no wild animal at all was there to be judged (0 of 0), the same emptiness as the missing deer above.
0fe3ae44d (1225_190551) has replaced this commit; GT3 takes that.

2 pass, 3 not; SCRIPT ERROR lines 1; leaks at exit: test_biome_fauna, test_yard_animals

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_fauna | PASS | 147 | 3.9 | 1 |
| test_creature_voices | **red** | 220 | 4.6 | 1 |
| test_creatures | **red** | 94 | 3.1 | 2 |
| test_settlement_animals | PASS | 90 | 3.1 | 1 |
| test_yard_animals | **red** | 128 | 4.3 | 1 |

test_creature_voices:
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
```

test_creatures:
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
```

test_yard_animals:
```
  [FAIL] LEVEL :: and so has nearly every wild one (steep banks leave a few no choice) - 0 of 0 across a step
```

# Result 1225_184316_creatures-lands_gt3 (part, 1 to come, 19:01 UTC, by GT3)
- branch: claude/prod-creatures-quarters @ eea259418; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_yard_animals.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_creature_voices, test_creatures: as on e6f3c75fa** (the goose 126 mm in the ground; stale: see the rows; creature_voices stands still at its deer, GT3 stopped it).
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
          at: _run (res://creatures/tests/test_creature_voices.gd:174)
          GDScript backtrace (most recent call first):

2 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_biome_fauna

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_fauna | PASS | 147 | 3.9 | 1 |
| test_creature_voices | **red** | 220 | 4.6 | 1 |
| test_creatures | **red** | 94 | 3.1 | 2 |
| test_settlement_animals | PASS | 90 | 3.1 | 1 |

test_creature_voices:
```
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
```

test_creatures:
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
```

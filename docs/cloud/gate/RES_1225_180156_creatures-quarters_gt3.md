# Result 1225_180156_creatures-quarters_gt3 (part, 1 to come, 18:26 UTC, by GT3)
- branch: claude/prod-creatures-quarters @ e6f3c75fa; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_creature_voices.** Whoever takes one of these: name it in your RES file, and it leaves this list.

1 pass, 2 not; SCRIPT ERROR lines 652; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creatures | **red** | 86 | 3.1 | 2 |
| test_quarter_beasts | **red** | 135 | 3.2 | 1 |
| test_settlement_animals | PASS | 108 | 3.1 | 2 |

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

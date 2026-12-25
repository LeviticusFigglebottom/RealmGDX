# Result 1225_184316_creatures-lands_gt3 (part, 4 to come, 18:55 UTC, by GT3)
- branch: claude/prod-creatures-quarters @ eea259418; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_biome_fauna, test_creature_voices, test_settlement_animals, test_yard_animals.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creatures | **red** | 94 | 3.1 | 2 |

test_creatures:
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -126.0 mm ["peck: head 126 mm", "sit: body 37 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
```

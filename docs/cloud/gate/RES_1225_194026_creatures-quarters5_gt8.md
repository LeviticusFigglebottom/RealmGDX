# Result 1225_194026_creatures-quarters5_gt8 (part, 5 to come, 20:15 UTC, by GT8)
- branch: claude/prod-creatures-quarters@2496470b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_creatures | **FAIL** | 2 | 218 | 0 | 1 |

**test_creatures** (rc=2, 218 s)
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -42.2 mm ["peck: head 42 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+pit_harness"] (run tools/creatures/bake_creatures.gd)
SUMMARY 930/932
```

**Taken by GT8, 19:48 UTC: test_quarter_beasts, test_settlement_animals, test_biome_fauna, test_creatures, test_yard_animals, test_creature_voices.** What is not named here is not mine.


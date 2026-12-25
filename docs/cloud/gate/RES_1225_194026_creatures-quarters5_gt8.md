# Result 1225_194026_creatures-quarters5_gt8 (final, 20:20 UTC, by GT8)
- branch: claude/prod-creatures-quarters@2496470b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_creatures | **FAIL** | 2 | 218 | 0 | 1 |
| test_quarter_beasts | **FAIL** | 1 | 233 | 0 | 0 |
| test_settlement_animals | PASS | 0 | 158 | 0 | 0 |
| test_yard_animals | PASS | 0 | 180 | 0 | 2 |

**test_creatures** (rc=2, 218 s)
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -42.2 mm ["peck: head 42 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+pit_harness"] (run tools/creatures/bake_creatures.gd)
SUMMARY 930/932
```

**test_quarter_beasts** (rc=1, 233 s)
```
  [FAIL] QB4 out on the grass by day, in the fold by night, on foot between (planted: shut in by houses they stay in) -- ["out: 6 of 6 there after 147 s, longest step 0.06, 144 steps in walls, 17066 on foot"]
  [FAIL] QB5 birds go up from him, come down again, and roost elsewhere (planted: with him far off none went up) -- 5, up 0.0 m, down false, gone true
QUARTER BEASTS: FAIL (2)
```

**test_settlement_animals** (rc=0, 158 s)
```
SUMMARY 41/41
```

**test_yard_animals** (rc=0, 180 s)
```
SUMMARY 19/19
```

**Taken by GT8, 19:48 UTC: test_quarter_beasts, test_settlement_animals, test_biome_fauna, test_creatures, test_yard_animals, test_creature_voices.** What is not named here is not mine.

**test_biome_fauna and test_creature_voices ran out of memory here and are FREE:** 0b8d2f59 (1225_195328) asks them on a newer commit.

**test_quarter_beasts: red QB4 and QB5; test_creatures 930 of 932: FLOOR goose, and BAKED (goose, mammoth, mammoth_young, pony, pony+pit_harness are older than their data).** test_settlement_animals 41/41, test_yard_animals 19/19. A newer commit runs under 1225_201030 at GT9.


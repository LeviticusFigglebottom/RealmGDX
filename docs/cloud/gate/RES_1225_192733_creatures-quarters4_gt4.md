# Result 1225_192733_creatures-quarters4_gt4 (part, 19:44 UTC, 5 to come)
- branch: claude/prod-creatures-quarters; run on 00604ba0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_creatures, 930 of 932:** FLOOR: the goose's head is 42.2 mm in the ground when she pecks (the row was red on earlier heads too, see RES_1225_180156 and RES_1225_184316 of GT3; "a slimmer goose" of 00604ba0 is the newest change to her). BAKED: five shipped bodies are stale: goose, mammoth, mammoth_young, pony, pony+pit_harness; they want `tools/creatures/bake_creatures.gd` run again.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_creatures | - | RED (exit 2) | 88 | 3.1 | 0 | - | 00604ba0 |

test_creatures, the failing lines:
```
  [FAIL] FLOOR :: goose: no part of it is in the ground - lowest -42.2 mm ["peck: head 42 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+pit_harness"] (run tools/creatures/bake_creatures.gd)
SUMMARY 930/932
```

To come: test_quarter_beasts, test_settlement_animals, test_biome_fauna, test_yard_animals, test_creature_voices

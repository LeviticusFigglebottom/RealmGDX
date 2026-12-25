# Result 1225_201030_creatures-quarters6_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-creatures-quarters @ fd275229; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 20:12 UTC: test_creatures, test_quarter_beasts, test_settlement_animals.** What is not named here is free.

**test_creatures: only BAKED is red: goose, mammoth, mammoth_young, pony and pony+pit_harness are stale against their present data** (128 baked). To be cured by `tools/creatures/bake_creatures.gd` on the branch; every other row green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_creatures | fd275229 | **FAIL** rc=1 | 94 | 3.2 | 0 |
| test_settlement_animals | fd275229 | pass | 94 | 3.3 | 0 |

**test_creatures** @ fd275229 (rc=1, 94 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+pit_harness"] (run tools/creatures/bake_creatures.gd)
SUMMARY 931/932
```

# Result 1225_201030_creatures-quarters6_gt9 (complete, by GT9)
- branch: claude/prod-creatures-quarters @ fd275229; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 20:12 UTC: test_creatures, test_quarter_beasts, test_settlement_animals.** What is not named here is free.

**test_creatures: only BAKED is red: goose, mammoth, mammoth_young, pony and pony+pit_harness are stale against their present data** (128 baked). To be cured by `tools/creatures/bake_creatures.gd` on the branch; every other row green.

**test_quarter_beasts: QB4 and QB5 red.** QB4: 6 of 6 out on the grass after 147 s, longest step 0.06, but **144 steps in walls**. QB5: five birds go up from him by 0.0 m, "come down" false, "gone" true. QB5 was red on the earlier heads as well (RES_1225_192733_gt4: 0 went up, 0.0 m), QB4 was green on 00604ba0 (GT4, quarters4), so it is new since; before that it was red for another reason (a step of 1.72).

test_creatures: the goose's bill in the ground (FLOOR, red on 2496470b, GT8) is mended here; the five stale bakes were stale there already.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_creatures | fd275229 | **FAIL** rc=1 | 94 | 3.2 | 0 |
| test_quarter_beasts | fd275229 | **FAIL** rc=1 | 181 | 3.3 | 0 |
| test_settlement_animals | fd275229 | pass | 94 | 3.3 | 0 |

**test_creatures** @ fd275229 (rc=1, 94 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+pit_harness"] (run tools/creatures/bake_creatures.gd)
SUMMARY 931/932
```

**test_quarter_beasts** @ fd275229 (rc=1, 181 s)
```
  [FAIL] QB4 out on the grass by day, in the fold by night, on foot between (planted: shut in by houses they stay in) -- ["out: 6 of 6 there after 147 s, longest step 0.06, 144 steps in walls, 17066 on foot"]
  [FAIL] QB5 birds go up from him, come down again, and roost elsewhere (planted: with him far off none went up) -- 5, up 0.0 m, down false, gone true
QUARTER BEASTS: FAIL (2)
```

# Result 1231_233506_quests-rr_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-dungeons-trial6-p4 @ 5bfa954e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 23:48 UTC: test_first_half, test_hurt_on_the_way, test_wagon_and_boy.** What is not named here is free.

**test_hurt_on_the_way, its first run anywhere: HU and EA green, two rows of getting off are red, both by little.** RR1: only the side of 225 degrees is named, where one place of fourteen has no room (eight tries "under or over her", two "not walkable"). RR2: two of the forty-nine paces on the hillside by the stable.
(test_first_half was killed for memory once by an import beside it and runs again; that is no verdict.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_half [--fixed-fps 60] | 5bfa954e | pass | 718 | 5.5 | 0 |
| test_hurt_on_the_way | 5bfa954e | **FAIL** rc=1 | 96 | 4.9 | 0 |
| test_wagon_and_boy | 5bfa954e | pass | 144 | 5.2 | 0 |

**test_hurt_on_the_way** @ 5bfa954e (rc=1, 96 s)
```
  [FAIL] RR1 from sixteen sides there is room to get off wherever the word can come -- [[[225, "oooxoooooooooo"]], { "under or over her": 8, "not walkable": 2 }]
  [FAIL] RR2 nor on the hillside by the stable's straight way, seven paces by seven -- [2, []]
```

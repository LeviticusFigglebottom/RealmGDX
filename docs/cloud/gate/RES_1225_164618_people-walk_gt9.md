# Result 1225_164618_people-walk_gt9 (complete, by GT9)
- branch: claude/prod-people-walk @ 27f16da9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 17:07 UTC: test_place_herd, test_place_beasts, test_shoulder_cloth, test_body_rules, test_figure_sculpt, test_arm_clear, test_arms_worn, test_figures, test_npc_kits, test_headgear.** What is not named here is free.

**test_place_beasts, 32 of 33:** only BS0 is red, 15 of the 28 kinds asked for have a place in this seed's country; every act and every beast that is there is green.
**test_shoulder_cloth, 3 of 4:** SC1, clothes show through it at 192 places; the test's lines are below.
The other eight are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_herd | 27f16da9 | pass | 36 | 3.2 | 0 |
| test_place_beasts | 27f16da9 | **FAIL** rc=1 | 295 | 5.3 | 0 |
| test_shoulder_cloth | 27f16da9 | **FAIL** rc=1 | 62 | 3.2 | 0 |
| test_body_rules | 27f16da9 | pass | 56 | 3.2 | 0 |
| test_figure_sculpt | 27f16da9 | pass | 48 | 3.2 | 0 |
| test_arm_clear | 27f16da9 | pass | 58 | 3.2 | 0 |
| test_arms_worn [--fixed-fps 60] | 27f16da9 | pass | 40 | 3.2 | 0 |
| test_figures | 27f16da9 | pass | 40 | 3.2 | 0 |
| test_npc_kits | 27f16da9 | pass | 38 | 3.2 | 0 |
| test_headgear | 27f16da9 | pass | 114 | 3.2 | 0 |

**test_place_beasts** @ 27f16da9 (rc=1, 295 s)
```
FAIL BS0 every kind asked for has a place in this country  [15 of 28]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 66, "dropped": 60, "make_ms_max": 2455.064, "set_ms_max": 38.842, "faces": 30304 }]
```

**test_shoulder_cloth** @ 27f16da9 (rc=1, 62 s)
```
  [FAIL] SC1 no clothes show through it: 192 wrong
```

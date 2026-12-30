# Result 1230_084331_weapons-port5_gt9 (complete, by GT9)
- branch: claude/prod-weapons-port-1229 @ 185da893; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 08:43 UTC: test_db_bosses_unit, test_vault_warden_answers.** What is not named here is free.
- **test_db_bosses_unit BU12, 41 of 42: your own change, the test is behind it.** Green on 6cde8006. In bosses.json the Warden's first half has lost the great sweep and the second overhead (`overhead, left_cut, thrust, right_cut`); it stands only in the second half now. The row plays the first half's six blows and asks for five kinds with the sweep the longest: 4 kinds, sweep 0.00 s. If the two halves are meant so, let the row take the sweep from the second half (`on_hp(0.45)` before it).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_unit | 185da893 | **FAIL** rc=1 | 62 | 3.4 | 0 |
| test_vault_warden_answers | 185da893 | pass | 92 | 5.0 | 0 |

**test_db_bosses_unit** @ 185da893 (rc=1, 62 s)
```
  [FAIL] BU12 named strokes: 4 shown in one round, the sweep longest (0.00 s, known 0.72, lit 0.92) and through a guard, the thrust 26 degrees wide; phase two opens with great_sweep
SUMMARY: 41/42 PASS, 1 FAIL
```

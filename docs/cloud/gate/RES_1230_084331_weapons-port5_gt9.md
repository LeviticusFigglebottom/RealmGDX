# Result 1230_084331_weapons-port5_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-weapons-port-1229 @ 185da893; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 08:43 UTC: test_db_bosses_unit, test_vault_warden_answers.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_unit | 185da893 | **FAIL** rc=1 | 62 | 3.4 | 0 |

**test_db_bosses_unit** @ 185da893 (rc=1, 62 s)
```
  [FAIL] BU12 named strokes: 4 shown in one round, the sweep longest (0.00 s, known 0.72, lit 0.92) and through a guard, the thrust 26 degrees wide; phase two opens with great_sweep
SUMMARY: 41/42 PASS, 1 FAIL
```

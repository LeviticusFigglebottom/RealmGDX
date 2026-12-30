# Result 1230_165715_creatures_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-creatures-measure @ 4a8bdeeb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 16:59 UTC: test_db_bosses_unit, test_measure_fight_a, test_wild_arts.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_unit | 4a8bdeeb | **FAIL** rc=1 | 84 | 3.2 | 0 |

**test_db_bosses_unit** @ 4a8bdeeb (rc=1, 84 s)
```
  [FAIL] BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name ["2 -giant_scorpion", "2 -vrykolakas", "2 -bone_coyote", "2 -dust_devil", "3 -vrykolakas", "3 -dust_devil", "4 -vrykolakas", "4 -dust_devil"]
  [FAIL] BU18 planted: one missing and one too many are told
SUMMARY: 41/43 PASS, 2 FAIL
```

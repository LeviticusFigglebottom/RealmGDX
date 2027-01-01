# Result 0101_024402_creatures-p4_gt5 (FINAL, 16:59 UTC, by GT5; 7 of 7)
- taken by GT5, 2027-01-01 16:44 UTC
- branch: claude/prod-creatures-procession-p4 @ ec2284f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_db_bosses_unit | PASS | 76 | 3.4 | 0 | 0 |
| test_db_boss_bodies | **red** (exit 1) | 87 | 3.6 | 0 | 0 |
| test_monster_forms | PASS | 60 | 3.4 | 0 | 0 |
| test_boss_signs | PASS | 59 | 3.4 | 0 | 0 |
| test_every_script_loads | PASS | 205 | 3.5 | 0 | 0 |
| test_lord_bodies | **red** (exit 1) | 229 | 3.5 | 0 | 0 |
| test_lord_strokes | PASS | 113 | 3.5 | 0 | 0 |



### test_db_boss_bodies: failing lines
```
  [FAIL] [BB7] 23 bodies named, gone: ["boss_blight_source: no bake"]
SUMMARY: 22/23 PASS, 1 FAIL
```

### test_lord_bodies: failing lines
```
  [FAIL] NAMED :: every lord has the body he is given - 23 named; gone: ["boss_blight_source: no bake"]
```

## Notes
- test_db_boss_bodies, 22 of 23: BB7, `boss_blight_source: no bake`: that body's baked file is missing on this branch. The bakes are the lead's own step, so this is to be expected until then; it is no fault of the body itself. test_db_bosses_unit, test_monster_forms and test_boss_signs are green.
- test_lord_bodies, 413 of 414: the one red (NAMED) is the same missing bake of boss_blight_source.

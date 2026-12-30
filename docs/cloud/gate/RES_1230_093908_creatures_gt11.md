# Result 1230_093908_creatures_gt11 (final, 10:09 UTC, by GT11)
- branch: claude/prod-creatures-fight @ 29e5fedb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11: both suites.

- **test_db_lord_event LE22 and LE21: the game does what it should, the planted halves do not bite.** LE22 [2, 2]: he comes twice with the pillar, but with planted_goes_round as well (wanted: under 2). LE21 [false, false]: he does not run, but with morale 50 he does not either. Red twice, the same. On 9f405f0f the whole suite was green (GT7, 1230_084901).
- **test_db_lord_roost RO7: red twice, the same.** The two values the row prints are right (it is down, "ground", and reels for 2.8 s of more than 2.0), so one it does not print is wrong: `up`, `shades == 0` or `reel_kind == "staggered"`. **Green on 9f405f0f (149 s): it came between that commit and 29e5fedb.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_lord_roost | 29e5fedb | **FAIL** rc=1 | 202 | 3.7 | 0 | 0 | 0 |
| test_db_lord_event | 29e5fedb | **FAIL** rc=1 | 600 | 3.7 | 0 | 0 | 1 |
| test_db_lord_roost (again, alone) | 29e5fedb | **FAIL** rc=1 | 203 | 3.7 | 0 | 0 | 0 |
| test_db_lord_event (again, alone) | 29e5fedb | **FAIL** rc=1 | 544 | 3.7 | 0 | 0 | 0 |
| test_db_lord_roost (base 9f405f0f) | 9f405f0f | pass | 149 | 3.7 | 0 | 0 | 0 |

**test_db_lord_roost** @ 29e5fedb (rc=1, 202 s)
```
  [FAIL] RO7 three hits in the air bring it down, and it lies open -- ground, 2.8 s
SUMMARY: 16/17 PASS, 1 FAIL
```

**test_db_lord_event** @ 29e5fedb (rc=1, 600 s)
```
  [FAIL] LE22 followed at the end of his last part he comes again with the pillar, twice; planted, he goes round before the man -- [2, 2]
  [FAIL] LE21 at the last of his health he does not run; planted with a beast's heart he does -- [false, false]
SUMMARY: 41/43 PASS, 2 FAIL
```

**test_db_lord_roost (again, alone)** @ 29e5fedb (rc=1, 203 s)
```
  [FAIL] RO7 three hits in the air bring it down, and it lies open -- ground, 2.8 s
SUMMARY: 16/17 PASS, 1 FAIL
```

**test_db_lord_event (again, alone)** @ 29e5fedb (rc=1, 544 s)
```
  [FAIL] LE22 followed at the end of his last part he comes again with the pillar, twice; planted, he goes round before the man -- [2, 2]
  [FAIL] LE21 at the last of his health he does not run; planted with a beast's heart he does -- [false, false]
SUMMARY: 41/43 PASS, 2 FAIL
```

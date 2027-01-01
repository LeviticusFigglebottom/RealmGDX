# Result 0101_110140_worldgen-w2-p4_gt4 (FINAL)
- branch: claude/prod-worldgen-five-try43-p4; run on 754557bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**frontier_colonies 1 to 4 green; dark_age 1 to 4: one row, TW1, two faults, both the wall of hamlet_4 in dark_age:3** (a gap of 14.9 m, twice, 13 m apart).
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_towns_whole dark_age 1 to 4 | only=dark_age:1,dark_age:2,dark_age:3,dark_age:4 | RED (exit 1) | 487 | 3.4 | 0 | - | 754557bf |
| test_towns_whole frontier_colonies 1 to 4 | only=frontier_colonies:1,frontier_colonies:2,frontier_colonies:3,frontier_colonies:4 | PASS | 420 | 3.3 | 0 | - | 754557bf |

test_towns_whole dark_age 1 to 4, the failing lines:
```
FAIL TW1 nothing askew, open or loose: 2 faults  [dark_age:3 wall hamlet_4: a gap of 14.9 m at (69, -1652); dark_age:3 wall hamlet_4: a gap of 14.9 m at (56, -1645)]
```

test_towns_whole dark_age 1 to 4, the lines asked for:
```
FAIL TW1 nothing askew, open or loose: 2 faults  [dark_age:3 wall hamlet_4: a gap of 14.9 m at (69, -1652); dark_age:3 wall hamlet_4: a gap of 14.9 m at (56, -1645)]
test_towns_whole: FAIL (1)
```

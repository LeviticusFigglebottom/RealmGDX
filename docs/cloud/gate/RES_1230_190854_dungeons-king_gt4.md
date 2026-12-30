# Result 1230_190854_dungeons-king_gt4 (part, 19:23 UTC, 3 to come)
- branch: claude/prod-dungeons-king-k; run on 5d45365d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 19:11 UTC: seeds 11 and 12, each on both shas (5d45365d and e92107fb), on one machine.** Free: seeds 14, 18, 19, 20.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 11 on 5d45365d | --seeds=11 --skills=steady,careful | RED (exit 1) | 485 | 4.0 | 0 | - | 5d45365d |

test_barrow_road seed 11 on 5d45365d, the failing lines:
```
  [FAIL] BR2 careful: 5 falls in 1 journeys
SUMMARY: 5/6 PASS, 1 FAIL
```

To come: test_barrow_road seed 11 on e92107fb, test_barrow_road seed 12 on 5d45365d, test_barrow_road seed 12 on e92107fb

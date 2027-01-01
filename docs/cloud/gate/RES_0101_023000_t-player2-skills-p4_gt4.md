# Result 0101_023000_t-player2-skills-p4_gt4 (part, 02:59 UTC, 2 to come)
- branch: claude/cloud-t-as-player-p4; run on f5452c6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_template_words | - | PASS | 268 | 5.7 | 0 | - | f5452c6c |
| test_night_in_the_hall | - | RED (exit 1) | 433 | 5.4 | 0 | - | f5452c6c |

test_night_in_the_hall, the failing lines:
```
FAIL NH4 he wakes at seven, one night later -- ["07:04", 1]
FAIL NH5 he wakes at seven, one night later -- ["07:04", 0]
NIGHT IN THE HALL: 18/20 passed
```

To come: test_sk_acts, test_sk_finesse

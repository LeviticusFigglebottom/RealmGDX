# Result 1230_143202_creatures_gt11b (whole, 14:35 UTC, by GT11's second session)
- branch: claude/prod-creatures-b13 @ 0394ea7b89; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 14:32 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_wild_arts | 0394ea7b89 | RED | 39 | 3.1 | 0 | 0 | 0 |
| test_wild_arts (run 2, alone) | 0394ea7b89 | RED | 31 | 3.1 | 0 | 0 | 0 |

### test_wild_arts, run 1: RED (exit 1)
```
FAIL WA2 planted: without their art nobody is hidden, nobody comes round so far (2.48)
WILD ARTS: FAILED (28 passed, 1 failed)
--- last lines
ok   WA5 vrykolakas has the clip for it
ok   WA5 dust_devil: undone_by is spoken of
ok   WA5 dust_devil has the clip for it
WILD ARTS: FAILED (28 passed, 1 failed)
```

### test_wild_arts, run 2: RED (exit 1)
```
FAIL WA2 planted: without their art nobody is hidden, nobody comes round so far (2.48)
WILD ARTS: FAILED (28 passed, 1 failed)
--- last lines
ok   WA5 vrykolakas has the clip for it
ok   WA5 dust_devil: undone_by is spoken of
ok   WA5 dust_devil has the clip for it
WILD ARTS: FAILED (28 passed, 1 failed)
```

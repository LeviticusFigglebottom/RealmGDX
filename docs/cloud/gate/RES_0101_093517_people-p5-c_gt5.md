# Result 0101_093517_people-p5-c_gt5 (partial, 10:08 UTC, by GT5; 2 of 3)
- taken by GT5, 2027-01-01 09:42 UTC
- branch: claude/prod-people-p5 @ 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_talk_scenes | **red** (exit 1) | 280 | 6.2 | 0 | 0 |
| test_talk_menu | PASS | 662 | 6.2 | 0 | 1 |

Still to come: test_talk_stakes

### test_talk_scenes: failing lines
```
  [FAIL] TS15 :: she calls him over once; put by, she opens no talk by herself, after a load neither -- [2, 1, 1]
TALK SCENES: FAIL (38 checks, 1 failed)
```

## Notes
- test_talk_scenes TS15, [2, 1, 1] for [1, 0, 0]: the same as on RES_0101_093517_people-p5-c_gt9, which has the cause: the test's own count, `first_keys(0)` reads the shipped example scene too. The other 37 checks are green, test_talk_menu is green.

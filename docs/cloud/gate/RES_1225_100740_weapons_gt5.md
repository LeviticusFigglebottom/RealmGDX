# Result 1225_100740_weapons_gt5 (final, 10:23 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 10:09 UTC
- branch: claude/prod-weapons-watch @ 50e7773f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_aim_clear | **red** (exit 1) | 526 | 4.4 | 0 | 1 |



### test_aim_clear: failing lines
```
  [FAIL] AC2 longbow, 5 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 15 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 24 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 40 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 60 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 5 m off, 0 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 40 m off, 15 degrees up, until the shot is down: what he holds before it, in 1 of 31 looks
  [FAIL] AC2 javelin, 15 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
```

## Notes
- test_throwing: GT10 claimed them first.
- test_shot_as_drawn: not run: green on 1a44d5f3, nothing that reaches it changed. 
- test_aim_clear on 50e7773f: one row says something: **longbow, 40 m off, 15 degrees up: what he holds is before the aim in 1 of 31 looks.** The other seven red rows of AC2 found nothing before it ('in 0 of 3 looks') and seem to be red for having looked only three times: six aim 20 degrees down, one is level at 5 m, shots that are down again at once.

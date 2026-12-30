# Result 1230_185857_creatures_gt4 (final)
- branch: claude/prod-creatures-wolfrow; run on 2d5b874d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**test_wolves_wary on 2d5b874d6d: green, 6 of 6, 0 SCRIPT ERROR.** It stands for 1230_185737 as well (the older sha was not run).

```
PASS WW1 by day they stand up, look and give voice, and nobody springs  [hour 11.0, wild 1, den 0, autumn | howled true, looked 419, sprang false, nearest 42.0 m]
PASS WW2 he comes on, and the one he comes at goes off  [9.0 m, then 25.0 m after 5.5 s of theirs; the nearest of all 19.2 m]
PASS WW2 planted: one that cannot go stays, and is told  [9.1 m, then 9.0 m]
PASS WW3 to one who limps they come nearer, and do not spring  [9.5 m, lure 1.0]
PASS WW4 a blow wakes them
PASS WW5 planted: with the rest called off the same man is started on
test_wolves_wary: 6/6 passed
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wolves_wary | - | PASS | 359 | 4.5 | 0 | - | 2d5b874d |

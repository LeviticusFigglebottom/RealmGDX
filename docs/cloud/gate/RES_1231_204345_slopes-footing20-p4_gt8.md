# Result 1231_204345_slopes-footing20-p4_gt8 (FINAL, 21:44 UTC, by GT8)
- branch: claude/prod-slopes-falls@48f376eb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_falls_footing | **FAIL** | 1 | 707 | 0 | 1 |

**test_falls_footing** (rc=1, 707 s)
```
FAIL FF4 66 places lie within the rock itself or up a tree, where no way leads; men who come at them from outside get into 12 [(-64.75, 34.24982, -205.5), (-63.5, 30.03382, -200.25), (-108.0, 25.42401, -173.0), (-101.25, 27.53201, -172.25), (-110.75, 22.62361, -172.0), (-109.25, 22.62986, -171.75), (-109.25, 23.22361, -171.5), (-108.75, 25.42401, -171.25), (-108.5, 20.9236, -170.5), (-108.25, 20.9236, -170.5), (-102.25, 15.92878, -153.0), (-102.0, 15.92878, -151.0)]; planted, the rock's body gone: into 65
(tail)
ok   FF1 0 of 62798 places round the falls hold a man [] (16 looked into); planted, a pit: 9 of 9
ok   FF1 planted, he does not work himself free: 1 of them hold him, 0 with it [(-98.5, 7.813282, -168.0)]
ok   FF2 5015 of 5030 places at the pool get up to the stream; planted, no jump: 0
ok   FF3 2316 places on the rock itself; planted, its body gone: 0
FAIL FF4 66 places lie within the rock itself or up a tree, where no way leads; men who come at them from outside get into 12 [(-64.75, 34.24982, -205.5), (-63.5, 30.03382, -200.25), (-108.0, 25.42401, -173.0), (-101.25, 27.53201, -172.25), (-110.75, 22.62361, -172.0), (-109.25, 22.62986, -171.75), 
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 20:45 UTC: test_falls_footing.** What is not named here is free.

**test_falls_footing: FF1, FF2 and FF3 are green now** (FF1: 0 of 62,798 places hold a man; two in a tree's fork on 749c6436). **Red is FF4 alone:** of the 66 places that lie within the rock or up a tree, "where no way leads", men sent at them from outside get into 12; the places stand in the row above. At least two of them, (-108.5, 20.9, -170.5) and (-108.25, 20.9, -170.5), are the two of the tree's fork that held a man on 749c6436: so a way does lead there, and FF1 leaves them out now.


# Result 1230_150347_slopes-free2_gt12 (part, 2 to come, by GT12, 15:30 UTC)
- branch: claude/prod-slopes-falls @ 7332e30932; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 1 not, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_falls_footing, test_plant_bodies.again.** What is not named here or below is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_plant_bodies | 7332e309 | **FAIL** rc=1 | 765 | 3.1 | 0 | 2 |

**test_plant_bodies** @ 7332e309 (rc=1, 765 s)
```
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 1 fails
```

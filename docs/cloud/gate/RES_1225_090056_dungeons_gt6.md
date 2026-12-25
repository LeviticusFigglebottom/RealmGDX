# Result 1225_090056_dungeons_gt6 (complete, by GT6)
- branch: claude/prod-mouths @ 8d17084f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_db_mouths_walk, test_db_mouths, 09:02 UTC. **What is not named here is free.**

**test_db_mouths_walk on 8d17084f: 142 of 142, no FAIL, no SCRIPT ERROR.** On f4b4cae0 GT8 had one red row (material names no palette has); those are mended. The lines asked for, whole:
```
  [PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
  [PASS] MW3 planted: a material no palette has is told
  [PASS] MW3 planted: pieces without their sills are told
  [PASS] MW3 planted: land left uncut over the stair of altar_ring is told
  [PASS] MW3 planted: a wall across the way is told
SUMMARY: 142/142 PASS, 0 FAIL
```
**test_db_mouths is green too:** both suites asked for here are, on 8d17084f.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_mouths_walk [--fixed-fps 60] | 8d17084f | pass | 279 | 3.4 | 0 |
| test_db_mouths | 8d17084f | pass | 207 | 3.2 | 0 |

test_db_mouths_walk [--fixed-fps 60] @ 8d17084f, lines asked for:
```
  [PASS] MW5 every step of a way in is one he walks up (48 were higher before their sills)
  [PASS] MW6 every material of every mouth is there
SUMMARY: 142/142 PASS, 0 FAIL
```

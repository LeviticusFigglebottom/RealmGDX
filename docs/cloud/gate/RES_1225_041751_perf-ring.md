# Result 1225_041751_perf-ring (complete, by GT6)
- branch: claude/prod-perf-ring @ a753bf80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 04:18 UTC.

GT10 answered both suites on this sha before mine began (RES_1225_041751_perf-ring_gt10.md): the two reds of test_region_far are the test's spot at (1000000, 5, 0), which the game takes for a dungeon. Same two rows here. test_region_safety is green there (297 s); mine I stopped (rc -15), it is no verdict. 07b88622 is the newer sha.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_far | a753bf80 | **FAIL** rc=1 | 213 | 5.3 | 0 |
| test_region_safety | a753bf80 | **FAIL** rc=-15 | 148 | 4.5 | 0 |

**test_region_far** @ a753bf80 (rc=1, 213 s)
```
FAIL right after the build sky stands under the mountains in 256 of 256 directions, and the card stays
FAIL in the frame the card lifts there is land up to the mountains in all 256 directions (open: 256)
REGION FAR: 2 FAILED (35 checks)
```

**test_region_safety** @ a753bf80 (rc=-15, 148 s)
```
... last lines:
ValleyWorld arrival: Actor9001 held at (600.00, 27.88, 100.00) until the ground there is live
ValleyWorld arrival: the ground at (600.00, 27.88, 100.00) was given up (0 s in all)
ValleyWorld arrival: Actor9001 waits at (648.00, 32.58, 100.00) instead
ValleyWorld arrival: Actor9001 set down at (648.00, 32.58, 100.00) after 0.3 s (not where it was bound)
ok   W5c ground that was given up: he is moved after 269 ms, and the world says so ([[Actor9001:<CharacterBody3D#1112060994258>, (600.0, 27.88039, 100.0), (648.0, 32.58472, 100.0), &"failed"]])
ok   W5c he stands on firm ground 48 m from where he was bound
ok   W6 the hamlet is read off the world position (4 plan hamlets)
ok   W6 every plan hamlet is a place in the open country to arrive at; an index that is no hamlet of the country is not
ok   W6 a record made in the country restores at its world position whatever hamlet the scene holds
ok   W6 an old record from Belorgard restores where it was
ok   W6 an old record from another hamlet's own valley goes to that hamlet's place in the country, or keeps the spawn when it is no hamlet of the country
--- R: Living Valley, region on
```

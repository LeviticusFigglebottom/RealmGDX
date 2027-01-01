# Result 0101_132722_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-creatures-doors-p4 @ 762ec728; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:28 UTC: test_every_script_loads, test_foe_doors, test_foe_doors_life.** What is not named here is free.

**test_foe_doors and every script green; test_foe_doors_life: FL1, FL2 and FL3 green (FL3 is cured), only the planted FL4 does not bite.** One had come in this time (true), and yet nobody stays in and nobody goes through a wall. Read from the code, not tried: `_till_in` ends in the very tick in which one of them is over the threshold, and he falls at once. Whoever stands just inside the arch goes straight back out through it without any DoorWay, so its absence costs nothing. Likely cure: let some seconds go by after `_till_in` (or wait till one stands away from the door, beyond `way[0]`) before DoorWay is turned off and he falls. For the game this red says nothing.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 762ec728 | pass | 150 | 3.7 | 0 |
| test_foe_doors [--fixed-fps 60] | 762ec728 | pass | 293 | 5.0 | 0 |
| test_foe_doors_life [--fixed-fps 60] | 762ec728 | **FAIL** rc=1 | 279 | 5.1 | 0 |

**test_foe_doors_life [--fixed-fps 60]** @ 762ec728 (rc=1, 279 s)
```
  [FAIL] FL4 planted (one had come in: true): 0 still inside, 0 steps through a wall
SUMMARY: 5/6 PASS, 1 FAIL
```

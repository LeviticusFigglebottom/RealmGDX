# Result 1223_110547_creatures (final, 16:09 UTC, by GT3)
- branch: claude/prod-roost-beast @ 1135bf31e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_db_trophy is not on this branch (no such file at 1135bf31; it came with the dungeons lane's e95ed115): not run.
**test_ws8_dungeon_occupants W3 (the giant spider's web, 0 cells in 40 frames) is the known old red**, the same line as on trial-s4b 731db32f and in 030604, 045220, 062308 and 062949; not this branch's.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dungeon_space | PASS | 871 | 1.8 | 3 |
| test_stealth_gather_integrated | PASS | 3 | 0.2 | 3 |
| test_ws8_dungeon_occupants | **red** | 149 | 1.8 | 3 |

test_ws8_dungeon_occupants:
```
  [FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.20 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (97432 ms)
```

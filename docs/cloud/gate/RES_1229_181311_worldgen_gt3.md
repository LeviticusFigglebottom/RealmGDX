# Result 1229_181311_worldgen_gt3 (final, 18:16 UTC, by GT3)
- branch: claude/cloud-z-final @ 86ae59887; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_house_entries_types_stilt_long_stilt_house | **red** | 54 | 3.3 | 1 |

test_house_entries_types_stilt_long_stilt_house:
```
FAIL the player's body goes in and out of every one of 4 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor"]
SUMMARY 1 FAILED
```

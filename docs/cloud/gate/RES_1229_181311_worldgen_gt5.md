# Result 1229_181311_worldgen_gt5 (final, 18:51 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-29 18:13 UTC
- branch: claude/cloud-z-final @ 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_house_entries_types_stilt_long_stilt_house | **red** (exit 1) | 75 | 3.3 | 0 | 0 |
| test_house_entries_types_stilt_long_stilt_house_fps60 | **red** (exit 1) | 47 | 3.3 | 0 | 0 |



### test_house_entries_types_stilt_long_stilt_house: failing lines
```
FAIL the player's body goes in and out of every one of 4 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor"]
SUMMARY 1 FAILED
```

### test_house_entries_types_stilt_long_stilt_house_fps60: failing lines
```
FAIL the player's body goes in and out of every one of 4 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor"]
SUMMARY 1 FAILED
```

## Notes
- GT5 ran this without the --fixed-fps 60 its header asks for; my fault, mended in my runner. The run is made once more as asked, row _fps60, and only that row counts.
- With --fixed-fps 60: the same four houses with the same numbers. So the red stands on 86ae5988: -1.16 m past the door, 1.31 m (stilt_house) and 1.18 m (stilt_long) under the floor; residents go in and out.

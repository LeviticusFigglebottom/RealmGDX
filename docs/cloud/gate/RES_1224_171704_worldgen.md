# Result 1224_171704_worldgen (part, 32 to come, 17:45 UTC, by GT3)
- branch: claude/prod-worldgen-home @ f9c0508bc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands | **red** | 65 | 2.0 | 3 |
| test_region_lands.on_shapes_9715e9a1 | **red** | 80 | 2.0 | 3 |
| test_region_lands.run2 | **red** | 82 | 2.0 | 3 |

test_region_lands:
```
FAIL medium frozen: 99 lands and more where there is ground for more, 3.9 on the mean (4 and 4 wanted)
SUMMARY 1 FAILED (80 worlds)
```

test_region_lands.on_shapes_9715e9a1:
```
FAIL medium frozen: 99 lands and more where there is ground for more, 3.9 on the mean (4 and 4 wanted)
SUMMARY 1 FAILED (80 worlds)
```

test_region_lands.run2:
```
FAIL medium frozen: 99 lands and more where there is ground for more, 3.9 on the mean (4 and 4 wanted)
SUMMARY 1 FAILED (80 worlds)
```

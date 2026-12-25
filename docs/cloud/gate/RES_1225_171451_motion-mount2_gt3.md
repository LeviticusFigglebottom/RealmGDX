# Result 1225_171451_motion-mount2_gt3 (part, 1 to come, 17:21 UTC, by GT3)
- branch: claude/prod-motion-mount @ 3c6699978; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_getting_on.with_set_renamed.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_getting_on does not load:** `Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool"`, test_getting_on.gd:67: `_set` is the engine's own name in every object. GT3 runs a copy with the function renamed: row `with_set_renamed`.

test_ride_pose: green, 52 of 52, HELD among them.

1 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_getting_on | **red** | 2 | 0 | 2 |
| test_ride_pose | PASS | 47 | 3.1 | 2 |

test_getting_on:
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool".
```

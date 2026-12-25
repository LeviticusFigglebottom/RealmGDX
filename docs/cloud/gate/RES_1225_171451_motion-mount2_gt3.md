# Result 1225_171451_motion-mount2_gt3 (part, 1 to come, 17:25 UTC, by GT3)
- branch: claude/prod-motion-mount @ 3c6699978; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_valley_mounts.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_getting_on does not load:** `Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool"`, test_getting_on.gd:67: `_set` is the engine's own name in every object. GT3 runs a copy with the function renamed: row `with_set_renamed`.

test_ride_pose: green, 52 of 52, HELD among them.

1 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_getting_on.with_set_renamed

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_getting_on | **red** | 2 | 0 | 2 |
| test_getting_on.with_set_renamed | **red** | 202 | 4.2 | 2 |
| test_ride_pose | PASS | 47 | 3.1 | 2 |

test_getting_on:
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool".
```

test_getting_on.with_set_renamed:
```
  [FAIL] FIGHT :: a dodge while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 1.70 m along, longest step 0.285 m, hp 100 of 100
  [FAIL] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.02 m over the ground, busy true, then -0.05 m along, longest step 1.139 m, hp 88 of 100
  [FAIL] FIGHT :: a dodge higher up brings him down again -- at 0.61, down after 9 ticks, longest step 1.096 m
  [FAIL] AGAIN :: the key higher up brings him down again -- at 0.61, down after 9 ticks, longest step 1.098 m
```

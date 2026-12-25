# Result 1225_171451_motion-mount2_gt3 (final, 17:33 UTC, by GT3)
- branch: claude/prod-motion-mount @ 3c6699978; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_getting_on does not load on this commit:** `Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool"`, test_getting_on.gd:67: `_set` is the engine's own name in every object. A copy with it renamed (row `with_set_renamed`) runs: 9 rows pass, 4 red.
- FIGHT a dodge, a blow while a foot is on the ground: he is free after 1 tick, but the longest step is 0.285 m and 1.139 m.
- FIGHT a dodge higher up, AGAIN the key higher up: down after 9 ticks, longest step 1.096 and 1.098 m.
So getting on by himself is right; being torn out of it moves him by a jump of more than a metre.

test_ride_pose: green, 52 of 52, HELD among them.

All rows of test_getting_on (from the copy):
    [PASS] SPOT :: there is an open place by the stable -- (16.24188, 2.25, 49.39855)
    [PASS] BESIDE :: he gets on at once from her left -- after 1 ticks, side 1, longest step 0.060 m
    [PASS] BESIDE :: he gets on at once from her right -- after 1 ticks, side -1, longest step 0.056 m
    [PASS] ROUND :: from before her head he walks to her side and gets on -- 74 ticks, side 1, steps 0.043 and 0.056 m, 0.96 m from her at the nearest
    [PASS] ROUND :: from behind her he walks to her side and gets on -- 66 ticks, side 1, steps 0.042 and 0.057 m, 0.96 m from her at the nearest
    [PASS] SHUT :: her left walled up, he gets on from her right -- 83 ticks, side -1, longest step 0.057 m
    [PASS] MIND :: his own step ends the walk -- led true, mounted false
    [FAIL] FIGHT :: a dodge while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 1.70 m along, longest step 0.285 m, hp 100 of 100
    [PASS] FIGHT :: a stroke while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 0.00 m along, longest step 0.070 m, hp 100 of 100
    [FAIL] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.02 m over the ground, busy true, then -0.05 m along, longest step 1.139 m, hp 88 of 100
    [FAIL] FIGHT :: a dodge higher up brings him down again -- at 0.61, down after 9 ticks, longest step 1.096 m
    [FAIL] AGAIN :: the key higher up brings him down again -- at 0.61, down after 9 ticks, longest step 1.098 m
    [PASS] PLANT :: without the walk he would glide -- longest step 0.153 m

**test_valley_mounts, 110 of 112:** `SWING :: forward held meanwhile rides her on the way she faces -- she turned 0.00 rad at most and went 0.05 m` (it wants more than 0.5 m; on f3e220c35 she went 3.88 m: so with the new way of getting on, forward held is not a ride yet when the row looks). PERF is the tick cost on a full box, no judgement.
test_valley_saddle was not run here: 39de4d1c0 has it (1225_173044, GT3 takes it).

1 pass, 3 not; SCRIPT ERROR lines 1; leaks at exit: test_getting_on.with_set_renamed, test_valley_mounts

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_getting_on | **red** | 2 | 0 | 2 |
| test_getting_on.with_set_renamed | **red** | 202 | 4.2 | 2 |
| test_ride_pose | PASS | 47 | 3.1 | 2 |
| test_valley_mounts | **red** | 247 | 4.6 | 1 |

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

test_valley_mounts:
```
  [FAIL] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 0.05 m
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 127.8 us, idle 4.5 us, live average 194.8 us
```

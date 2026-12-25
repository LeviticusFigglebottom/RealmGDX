# Result 1225_173044_motion-mount3_gt3 (part, 1 to come, 17:56 UTC, by GT3)
- branch: claude/prod-motion-mount @ 39de4d1c0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_n_horse_e2e.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_getting_on loads now: 12 of 13.** Red: `FIGHT :: a blow while a foot is on the ground sets him free beside her -- free after 2 ticks, 0.02 m over the ground, then -0.05 m along, longest step 1.081 m (a dodge on foot 0.298), hp 88 of 100`. The dodge (0.281 m) and coming down again higher up (0.087 and 0.089 m) are mended.

**test_every_script_loads, one red:** `res://mounts/tests/test_saddle_fight.gd` does not load: `The function signature doesn't match the parent. Parent signature is "_carry(RigActor, HorseBody, int) -> void"`, line 64.

All rows of test_getting_on:
    [PASS] SPOT :: there is an open place by the stable -- (16.24188, 2.25, 49.39855)
    [PASS] BESIDE :: he gets on at once from her left -- after 1 ticks, side 1, longest step 0.060 m
    [PASS] BESIDE :: he gets on at once from her right -- after 1 ticks, side -1, longest step 0.057 m
    [PASS] ROUND :: from before her head he walks to her side and gets on -- 74 ticks, side 1, steps 0.043 and 0.056 m, 0.96 m from her at the nearest
    [PASS] ROUND :: from behind her he walks to her side and gets on -- 66 ticks, side 1, steps 0.042 and 0.057 m, 0.96 m from her at the nearest
    [PASS] SHUT :: her left walled up, he gets on from her right -- 83 ticks, side -1, longest step 0.056 m
    [PASS] MIND :: his own step ends the walk -- led true, mounted false
    [PASS] FIGHT :: a dodge while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 1.70 m along, longest step 0.281 m (a dodge on foot 0.298), hp 100 of 100
    [PASS] FIGHT :: a stroke while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 0.00 m along, longest step 0.065 m (a dodge on foot 0.298), hp 100 of 100
    [FAIL] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 2 ticks, 0.02 m over the ground, busy true, then -0.05 m along, longest step 1.081 m (a dodge on foot 0.298), hp 88 of 100
    [PASS] FIGHT :: a dodge higher up brings him down again -- at 0.61, down after 10 ticks, longest step 0.087 m
    [PASS] AGAIN :: the key higher up brings him down again -- at 0.61, down after 10 ticks, longest step 0.089 m
    [PASS] PLANT :: without the walk he would glide -- longest step 0.154 m

3 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_getting_on, test_key_as_told, test_valley_saddle, test_we_horse_keys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 129 | 3.0 | 1 |
| test_getting_on | **red** | 189 | 4.3 | 1 |
| test_key_as_told | PASS | 282 | 4.5 | 1 |
| test_valley_saddle | PASS | 408 | 4.6 | 1 |
| test_we_horse_keys | PASS | 324 | 4.6 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_carry(RigActor, HorseBody, int) -> void".
FAIL ES0 3497 scripts load  [res://mounts/tests/test_saddle_fight.gd]
```

test_getting_on:
```
  [FAIL] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 2 ticks, 0.02 m over the ground, busy true, then -0.05 m along, longest step 1.081 m (a dodge on foot 0.298), hp 88 of 100
```

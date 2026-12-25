# Result 1225_173044_motion-mount3_gt3 (part, 4 to come, 17:42 UTC, by GT3)
- branch: claude/prod-motion-mount @ 39de4d1c0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_key_as_told, test_n_horse_e2e, test_valley_saddle, test_we_horse_keys.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_getting_on

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 129 | 3.0 | 1 |
| test_getting_on | **red** | 189 | 4.3 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_carry(RigActor, HorseBody, int) -> void".
FAIL ES0 3497 scripts load  [res://mounts/tests/test_saddle_fight.gd]
```

test_getting_on:
```
  [FAIL] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 2 ticks, 0.02 m over the ground, busy true, then -0.05 m along, longest step 1.081 m (a dodge on foot 0.298), hp 88 of 100
```

# Result 1225_091335_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-watch @ 1a44d5f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 5

taken by GT6: suites test_shot_as_drawn, test_camera_lock_mouse, test_open_shoulder, test_every_script_loads, 09:15 UTC. **What is not named here is free.**

**test_camera_lock_mouse green. test_shot_as_drawn, one red row of 101:** AS2, walking to his right: true to 0.1 degrees in 57 ticks of the draw, 8.3 off at the loose. Once more, and on the parent 74a8c727 (rows "again", "the_parent"), before anybody looks for a cause.

**test_every_script_loads: one script of 3321 does not load on 1a44d5f3, the new test itself:** `test_aim_clear.gd:39` calls `_find()` without `await`. e1582b82, pushed since, puts it in; both suites run on that sha here. No script of the game is touched.
**test_shot_as_drawn is green on the second run (101 of 101), same sha:** the 8.3 degrees at the loose, walking to his right, come and go. test_open_shoulder is green.
On the parent 74a8c727 that row is green too (0.0 at the loose). A guess from the numbers: on this walk the mark leaps 6 to 8 times (something comes between him and it); the draw lets those ticks off, the loose does not, so a leap in the very tick of the loose shows as 8 degrees. The new lens need not be the cause.

**On e1582b82 every script loads. test_aim_clear, its first run anywhere here, 41 of 43. Who shoots sees his arrow arrive, near and far, up and down; both red rows are at 5 m:**
- longbow, 5 m off, 20 degrees down: nothing of him is before it, but the row wants more than 3 looks and the arrow is down after 3 (`r.looks > 3`; at 15 m and further it is 4). The row's own count, no fault seen.
- longbow, 5 m off, 15 degrees up: what he holds is before the line in 1 of 50 looks. All the other distances have 0 of 50.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn | 1a44d5f3 | **FAIL** rc=1 | 297 | 4.6 | 0 |
| test_camera_lock_mouse | 1a44d5f3 | pass | 54 | 3.1 | 0 |
| test_open_shoulder [--fixed-fps 60] | 1a44d5f3 | pass | 128 | 4.3 | 0 |
| test_every_script_loads | 1a44d5f3 | **FAIL** rc=1 | 141 | 3.1 | 1 |
| test_shot_as_drawn (again) | 1a44d5f3 | pass | 295 | 4.7 | 0 |
| test_shot_as_drawn (the_parent) | 74a8c727 | pass | 309 | 4.7 | 0 |
| test_every_script_loads | e1582b82 | pass | 159 | 3.1 | 0 |
| test_aim_clear [--fixed-fps 60] | e1582b82 | **FAIL** rc=1 | 424 | 4.6 | 0 |

**test_shot_as_drawn** @ 1a44d5f3 (rc=1, 297 s)
```
  [FAIL] AS2 walking to his right: the arrow is at most 0.1 degrees off its way in 57 ticks of the draw (7 after a leap of the mark let off), 8.3 at the loose
```

**test_every_script_loads** @ 1a44d5f3 (rc=1, 141 s)
```
SCRIPT ERROR: Parse Error: Function "_find()" is a coroutine, so it must be called with "await".
FAIL ES0 3321 scripts load  [res://scenes/valley/tests/test_aim_clear.gd]
```

**test_aim_clear [--fixed-fps 60]** @ e1582b82 (rc=1, 424 s)
```
  [FAIL] AC2 longbow, 5 m off, -20 degrees up, until the shot is down: nothing of him is before it, in 0 of 3 looks
  [FAIL] AC2 longbow, 5 m off, 15 degrees up, until the shot is down: what he holds before it, in 1 of 50 looks
```

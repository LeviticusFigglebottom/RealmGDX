# Result 1225_165154_motion-mount1_gt9 (complete, by GT9)
- branch: claude/prod-motion-mount @ f20e2ce1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 16:54 UTC: test_ride_pose.** What is not named here is free.

**The rows asked for, whole:**
```
  [PASS] HELD :: mount: something carries him all the way — 0 ticks at most with nothing under him, his soles 0.00 m up then; 0:floor 57:iron 
  [PASS] MOUNT :: the climb starts where the hips stood beside her — 0.013 m
  [PASS] MOUNT :: the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm — largest step 0.063 m, largest change 0.013 m
  [PASS] MOUNT :: the hips rise over the seat on the way — peak 2.00 seat 1.75
  [PASS] MOUNT :: mount_start and mount_seated are emitted — [&"mount_start", &"mount_seated"]
  [FAIL] SHEATHE :: the sword is at the belt before his hips leave the place he stood in — put away at tick 14, off the ground at 3
  [PASS] HELD :: dismount: something carries him all the way — 0 ticks at most with nothing under him, his soles 0.00 m up then; 0:iron 4:seat 13:hands 39:floor 
  [PASS] HELD :: planted: beside her with his feet in the air nothing carries him — ["", 0.2994772195816]
  [PASS] DISMOUNT :: in the first frame he still sits: his knee is where it was — 0.27 m before the hip, 0.27 before
  [PASS] DISMOUNT :: his hands are on the saddle until his feet are down — 46 ticks, 0.077 m off at the worst
  [PASS] DISMOUNT :: no hand reaches out into the air: what lets go falls to his side at once — 2 ticks with a hand up and nothing in it
  [PASS] DISMOUNT :: the descent starts in the saddle — 0.012 m
  [PASS] DISMOUNT :: the hips never jump: at most 5.4 m/s, no step changes by 2 cm — largest step 0.063 m, largest change 0.009 m
  [PASS] DISMOUNT :: it ends standing beside her — hips 0.81 m over the feet (standing 0.84)
  [PASS] DISMOUNT :: dismount_start and dismount_land are emitted
SUMMARY 51/52
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ride_pose | f20e2ce1 | **FAIL** rc=1 | 44 | 3.3 | 0 |

**test_ride_pose** @ f20e2ce1 (rc=1, 44 s)
```
  [FAIL] SHEATHE :: the sword is at the belt before his hips leave the place he stood in — put away at tick 14, off the ground at 3
SUMMARY 51/52
```

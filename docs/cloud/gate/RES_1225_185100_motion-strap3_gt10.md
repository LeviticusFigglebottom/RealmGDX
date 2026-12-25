# Result 1225_185100_motion-strap3_gt10 (complete, by GT10)
- branch: claude/prod-motion-mount @ a9ca0dd7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 19:09 UTC, whole.** An import comes first.

**test_ride_pose: one row red, MOUNT: "both hands are on the saddle until he is over it": 0.294 m off at the worst, the left hand, at 0.82 of the way; the STRAP rows are green. test_getting_on: green, every row below.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ride_pose | a9ca0dd7 | **FAIL** rc=1 | 58 | 3.3 | 0 |
| test_getting_on | a9ca0dd7 | pass | 163 | 4.4 | 0 |

**test_ride_pose** @ a9ca0dd7 (rc=1, 58 s)
```
  [FAIL] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.294 m off at the worst: l at 0.82, (0.340194, 0.069147, 0.28095)
SUMMARY 60/61
```

test_ride_pose @ a9ca0dd7, lines asked for:
```
  [FAIL] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.294 m off at the worst: l at 0.82, (0.340194, 0.069147, 0.28095)
  [PASS] MOUNT :: the climb starts where the hips stood beside her — 0.000 m
  [PASS] MOUNT :: the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm — largest step 0.058 m, largest change 0.007 m
  [PASS] MOUNT :: the hips rise over the seat on the way — peak 1.92 seat 1.75
  [PASS] MOUNT :: mount_start and mount_seated are emitted — [&"mount_start", &"mount_seated"]
  [PASS] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.453 with nobody
  [PASS] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.453 with nobody
  [PASS] STRAP :: walk: it stays that long — 0.010 m longer or shorter at worst
  [PASS] STRAP :: trot: it stays that long — 0.010 m longer or shorter at worst
  [PASS] STRAP :: canter: it stays that long — 0.010 m longer or shorter at worst
  [PASS] STRAP :: gallop: it stays that long — 0.010 m longer or shorter at worst
  [PASS] DISMOUNT :: in the first frame he still sits: his knee is where it was — 0.17 m before the hip, 0.17 before
  [PASS] DISMOUNT :: his hands are on the saddle until his feet are down — 46 ticks, 0.077 m off at the worst
  [PASS] DISMOUNT :: no hand reaches out into the air: what lets go falls to his side at once — 2 ticks with a hand up and nothing in it
  [PASS] DISMOUNT :: the descent starts in the saddle — 0.012 m
  [PASS] DISMOUNT :: the hips never jump: at most 5.4 m/s, no step changes by 2 cm — largest step 0.063 m, largest change 0.009 m
  [PASS] DISMOUNT :: it ends standing beside her — hips 0.81 m over the feet (standing 0.84)
  [PASS] DISMOUNT :: dismount_start and dismount_land are emitted
SUMMARY 60/61
```

test_getting_on @ a9ca0dd7, lines asked for:
```
  [PASS] SPOT :: there is an open place by the stable -- (16.24188, 2.25, 49.39855)
  [PASS] BESIDE :: he gets on at once from her left -- after 1 ticks, side 1, longest step 0.058 m
  [PASS] BESIDE :: he gets on at once from her right -- after 1 ticks, side -1, longest step 0.054 m
  [PASS] ROUND :: from before her head he walks to her side and gets on -- 74 ticks, side 1, steps 0.043 and 0.054 m, 0.96 m from her at the nearest
  [PASS] ROUND :: from behind her he walks to her side and gets on -- 66 ticks, side 1, steps 0.042 and 0.054 m, 0.96 m from her at the nearest
  [PASS] SHUT :: her left walled up, he gets on from her right -- 83 ticks, side -1, longest step 0.054 m
  [PASS] MIND :: his own step ends the walk -- led true, mounted false
  [PASS] FIGHT :: a dodge while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 1.70 m along, longest step 0.282 m (a dodge on foot 0.297), hp 100 of 100
  [PASS] FIGHT :: a stroke while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 0.00 m along, longest step 0.065 m (a dodge on foot 0.297), hp 100 of 100
  [PASS] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 3 ticks, 0.02 m over the ground, busy true, then 0.00 m along, longest step 0.033 m (a dodge on foot 0.297), hp 88 of 100
  [PASS] FIGHT :: a dodge higher up brings him down again -- at 0.61, down after 10 ticks, longest step 0.086 m
  [PASS] AGAIN :: the key higher up brings him down again -- at 0.61, down after 10 ticks, longest step 0.088 m
  [PASS] PLANT :: without the walk he would glide -- longest step 0.154 m
```

# Result 1225_175054_motion-mount4_gt10 (complete, by GT10)
- branch: claude/motion-mount-trace2 @ 24b1e9c4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 17:52 UTC, whole.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ride_pose | 24b1e9c4 | **FAIL** rc=1 | 44 | 3.3 | 0 |

**test_ride_pose** @ 24b1e9c4 (rc=1, 44 s)
```
  [FAIL] TR 0.38 r from the seat (0.215181, -0.256807, -0.247304), 0.06 off
  [FAIL] TR 0.38 l from the seat (0.23358, -0.232954, 0.218944), 0.07 off
  [FAIL] TR 0.41 r from the seat (0.215181, -0.256679, -0.247304), 0.06 off
  [FAIL] TR 0.41 l from the seat (0.21737, -0.21965, 0.224114), 0.06 off
  [FAIL] TR 0.45 r from the seat (0.207856, -0.240015, -0.247304), 0.06 off
  [FAIL] TR 0.45 l from the seat (0.207856, -0.201461, 0.224985), 0.06 off
  [FAIL] TR 0.49 r from the seat (0.183811, -0.187587, -0.24724), 0.06 off
  [FAIL] TR 0.49 l from the seat (0.183811, -0.149032, 0.22505), 0.06 off
  [FAIL] TR 0.52 r from the seat (0.148238, -0.111734, -0.246964), 0.06 off
  [FAIL] TR 0.52 l from the seat (0.148238, -0.073179, 0.225325), 0.06 off
  [FAIL] TR 0.56 r from the seat (0.107262, -0.025294, -0.246512), 0.06 off
  [FAIL] TR 0.56 l from the seat (0.107262, 0.01326, 0.225777), 0.06 off
  [FAIL] TR 0.59 r from the seat (0.067046, 0.058892, -0.245926), 0.06 off
  [FAIL] TR 0.59 l from the seat (0.067046, 0.097446, 0.226363), 0.06 off
  [FAIL] TR 0.63 r from the seat (0.033749, 0.128675, -0.245248), 0.06 off
  [FAIL] TR 0.63 l from the seat (0.033749, 0.167229, 0.227041), 0.08 off
  [FAIL] TR 0.66 r from the seat (-0.082314, 0.183252, -0.286254), 0.15 off
  [FAIL] TR 0.66 l from the seat (0.013533, 0.209181, 0.227768), 0.11 off
  [FAIL] TR 0.70 r from the seat (0.011225, 0.171535, -0.24902), 0.09 off
  [FAIL] TR 0.70 l from the seat (0.008783, 0.218164, 0.228502), 0.12 off
  [FAIL] TR 0.74 r from the seat (0.006083, 0.184721, -0.232315), 0.09 off
  [FAIL] TR 0.74 l from the seat (0.006083, 0.222396, 0.229198), 0.12 off
  [FAIL] TR 0.77 r from the seat (0.003691, 0.194808, -0.147313), 0.09 off
  [FAIL] TR 0.77 l from the seat (0.003691, 0.225594, 0.229811), 0.13 off
  [FAIL] TR 0.81 r from the seat (0.001775, 0.207447, -0.015237), 0.11 off
  [FAIL] TR 0.81 l from the seat (0.001775, 0.227489, 0.230277), 0.13 off
  [FAIL] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.145 m off at the worst: r at 0.66, from the seat (-0.082314, 0.183252, -0.286254)
SUMMARY 52/53
```

test_ride_pose @ 24b1e9c4, lines asked for:
```
  [FAIL] TR 0.38 r from the seat (0.215181, -0.256807, -0.247304), 0.06 off
  [FAIL] TR 0.38 l from the seat (0.23358, -0.232954, 0.218944), 0.07 off
  [FAIL] TR 0.41 r from the seat (0.215181, -0.256679, -0.247304), 0.06 off
  [FAIL] TR 0.41 l from the seat (0.21737, -0.21965, 0.224114), 0.06 off
  [FAIL] TR 0.45 r from the seat (0.207856, -0.240015, -0.247304), 0.06 off
  [FAIL] TR 0.45 l from the seat (0.207856, -0.201461, 0.224985), 0.06 off
  [FAIL] TR 0.49 r from the seat (0.183811, -0.187587, -0.24724), 0.06 off
  [FAIL] TR 0.49 l from the seat (0.183811, -0.149032, 0.22505), 0.06 off
  [FAIL] TR 0.52 r from the seat (0.148238, -0.111734, -0.246964), 0.06 off
  [FAIL] TR 0.52 l from the seat (0.148238, -0.073179, 0.225325), 0.06 off
  [FAIL] TR 0.56 r from the seat (0.107262, -0.025294, -0.246512), 0.06 off
  [FAIL] TR 0.56 l from the seat (0.107262, 0.01326, 0.225777), 0.06 off
  [FAIL] TR 0.59 r from the seat (0.067046, 0.058892, -0.245926), 0.06 off
  [FAIL] TR 0.59 l from the seat (0.067046, 0.097446, 0.226363), 0.06 off
  [FAIL] TR 0.63 r from the seat (0.033749, 0.128675, -0.245248), 0.06 off
  [FAIL] TR 0.63 l from the seat (0.033749, 0.167229, 0.227041), 0.08 off
  [FAIL] TR 0.66 r from the seat (-0.082314, 0.183252, -0.286254), 0.15 off
  [FAIL] TR 0.66 l from the seat (0.013533, 0.209181, 0.227768), 0.11 off
  [FAIL] TR 0.70 r from the seat (0.011225, 0.171535, -0.24902), 0.09 off
  [FAIL] TR 0.70 l from the seat (0.008783, 0.218164, 0.228502), 0.12 off
  [FAIL] TR 0.74 r from the seat (0.006083, 0.184721, -0.232315), 0.09 off
  [FAIL] TR 0.74 l from the seat (0.006083, 0.222396, 0.229198), 0.12 off
  [FAIL] TR 0.77 r from the seat (0.003691, 0.194808, -0.147313), 0.09 off
  [FAIL] TR 0.77 l from the seat (0.003691, 0.225594, 0.229811), 0.13 off
  [FAIL] TR 0.81 r from the seat (0.001775, 0.207447, -0.015237), 0.11 off
  [FAIL] TR 0.81 l from the seat (0.001775, 0.227489, 0.230277), 0.13 off
  [FAIL] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.145 m off at the worst: r at 0.66, from the seat (-0.082314, 0.183252, -0.286254)
  [PASS] MOUNT :: the climb starts where the hips stood beside her — 0.000 m
  [PASS] MOUNT :: the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm — largest step 0.061 m, largest change 0.007 m
  [PASS] MOUNT :: the hips rise over the seat on the way — peak 1.95 seat 1.75
  [PASS] MOUNT :: mount_start and mount_seated are emitted — [&"mount_start", &"mount_seated"]
  [PASS] DISMOUNT :: in the first frame he still sits: his knee is where it was — 0.27 m before the hip, 0.27 before
  [PASS] DISMOUNT :: his hands are on the saddle until his feet are down — 46 ticks, 0.077 m off at the worst
  [PASS] DISMOUNT :: no hand reaches out into the air: what lets go falls to his side at once — 2 ticks with a hand up and nothing in it
  [PASS] DISMOUNT :: the descent starts in the saddle — 0.012 m
  [PASS] DISMOUNT :: the hips never jump: at most 5.4 m/s, no step changes by 2 cm — largest step 0.063 m, largest change 0.009 m
  [PASS] DISMOUNT :: it ends standing beside her — hips 0.81 m over the feet (standing 0.84)
  [PASS] DISMOUNT :: dismount_start and dismount_land are emitted
SUMMARY 52/53
```

# Result 1225_193216_motion-strap4_gt8 (final, 19:52 UTC, by GT8)
- branch: claude/prod-motion-mount@70b9dff0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 144 | 0 | 0 |
| test_getting_on | PASS | 0 | 158 | 0 | 1 |
| test_n_horse_e2e | PASS | 0 | 291 | 0 | 1 |
| test_ride_pose | **FAIL** | 1 | 41 | 0 | 1 |
| test_saddle_pass | PASS | 0 | 190 | 0 | 0 |
| test_valley_mounts | **FAIL** | 2 | 255 | 0 | 2 |
| test_valley_saddle | PASS | 0 | 383 | 0 | 2 |

**test_every_script_loads** (rc=0, 144 s)
```
```

**test_getting_on** (rc=0, 158 s)
```
```

**test_n_horse_e2e** (rc=0, 291 s)
```
test_n_horse_e2e: 13 passed, 0 failed
```

**test_ride_pose** (rc=1, 41 s)
```
  [FAIL] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.364 m off at the worst: l at 0.38, (0.242486, -0.662052, 0.405919)
SUMMARY 60/61
(tail)
  [PASS] DISMOUNT :: it ends standing beside her — hips 0.81 m over the feet (standing 0.84)
  [PASS] SHEATHE :: the blade is bare in his hand
  [PASS] SHEATHE :: on his feet again he has it in his hand
  [PASS] DISMOUNT :: dismount_start and dismount_land are emitted
  [PASS] WHISTLE :: the left hand comes to the mouth — closest 0.078 m
  [PASS] WHISTLE :: the whistle beat is emitted
  [PASS] ORPHANS :: no orphan nodes — orphans=0
SUMMARY 60/61
```

**test_saddle_pass** (rc=0, 190 s)
```
```

**test_valley_mounts** (rc=2, 255 s)
```
  [FAIL] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 0.05 m
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 119.7 us, idle 4.1 us, live average 214.3 us
SUMMARY 110/112
```

**test_valley_saddle** (rc=0, 383 s)
```
VALLEY_SADDLE_SUMMARY: passed=55 failed=0
```

**Taken by GT8, 19:36 UTC: test_ride_pose, test_getting_on, test_every_script_loads, test_valley_mounts, test_n_horse_e2e, test_valley_saddle, test_saddle_pass.** What is not named here is not mine.

**test_ride_pose 60 of 61: one MOUNT row red.** Its FAIL and MOUNT rows and the TR lines from 0.36 on:
```
  [FAIL] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.364 m off at the worst: l at 0.38, (0.242486, -0.662052, 0.405919)
  [PASS] DISMOUNT :: dismount_start and dismount_land are emitted
  [PASS] DISMOUNT :: his hands are on the saddle until his feet are down — 46 ticks, 0.077 m off at the worst
  [PASS] DISMOUNT :: in the first frame he still sits: his knee is where it was — 0.17 m before the hip, 0.17 before
  [PASS] DISMOUNT :: it ends standing beside her — hips 0.81 m over the feet (standing 0.84)
  [PASS] DISMOUNT :: no hand reaches out into the air: what lets go falls to his side at once — 2 ticks with a hand up and nothing in it
  [PASS] DISMOUNT :: the descent starts in the saddle — 0.012 m
  [PASS] DISMOUNT :: the hips never jump: at most 5.4 m/s, no step changes by 2 cm — largest step 0.063 m, largest change 0.009 m
  [PASS] MOUNT :: mount_start and mount_seated are emitted — [&"mount_start", &"mount_seated"]
  [PASS] MOUNT :: the climb starts where the hips stood beside her — 0.000 m
  [PASS] MOUNT :: the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm — largest step 0.058 m, largest change 0.007 m
  [PASS] MOUNT :: the hips rise over the seat on the way — peak 1.92 seat 1.75
   TR 0.38 r (0.215181, -0.381807, -0.198554), 0.06 off
   TR 0.38 l (0.242486, -0.662052, 0.405919), 0.36 off
   TR 0.39 r (0.215181, -0.381806, -0.198554), 0.06 off
   TR 0.39 l (0.194398, -0.576144, 0.35474), 0.26 off
   TR 0.40 r (0.215181, -0.381802, -0.198554), 0.06 off
   TR 0.40 l (0.170032, -0.507449, 0.308323), 0.19 off
   TR 0.41 r (0.215181, -0.381679, -0.198554), 0.06 off
   TR 0.41 l (0.160777, -0.455242, 0.275662), 0.14 off
   TR 0.43 r (0.214807, -0.380613, -0.198554), 0.06 off
   TR 0.43 l (0.167291, -0.427054, 0.273735), 0.11 off
   TR 0.44 r (0.212371, -0.375066, -0.198554), 0.06 off
   TR 0.44 l (0.175222, -0.399343, 0.273735), 0.08 off
   TR 0.45 r (0.207856, -0.365015, -0.198554), 0.05 off
   TR 0.45 l (0.18211, -0.367878, 0.273735), 0.05 off
   TR 0.46 r (0.201474, -0.350924, -0.198617), 0.03 off
   TR 0.46 l (0.188209, -0.332912, 0.273717), 0.02 off
   TR 0.47 r (0.193095, -0.333045, -0.200633), 0.01 off
   TR 0.47 l (0.194518, -0.296094, 0.273114), 0.01 off
   TR 0.49 r (0.182824, -0.312164, -0.204963), 0.01 off
   TR 0.49 l (0.187412, -0.278298, 0.271712), 0.01 off
   TR 0.50 r (0.171034, -0.28932, -0.210952), 0.02 off
   TR 0.50 l (0.180248, -0.259268, 0.269554), 0.01 off
   TR 0.51 r (0.158052, -0.265517, -0.217993), 0.02 off
   TR 0.51 l (0.173051, -0.239287, 0.266676), 0.01 off
   TR 0.52 r (0.144044, -0.24167, -0.225457), 0.03 off
   TR 0.52 l (0.165959, -0.21821, 0.263113), 0.01 off
   TR 0.53 r (0.129006, -0.218433, -0.232917), 0.04 off
   TR 0.53 l (0.158658, -0.196887, 0.259121), 0.02 off
   TR 0.55 r (0.112943, -0.196131, -0.239832), 0.05 off
   TR 0.55 l (0.1514, -0.175198, 0.254665), 0.02 off
   TR 0.56 r (0.129975, -0.0351, -0.132351), 0.06 off
   TR 0.56 l (0.076667, -0.050772, 0.305345), 0.02 off
   TR 0.57 r (0.109777, -0.033818, -0.133658), 0.04 off
   TR 0.57 l (0.075064, -0.038388, 0.299023), 0.01 off
   TR 0.58 r (0.086542, -0.032552, -0.129647), 0.02 off
   TR 0.58 l (0.07534, -0.024247, 0.292785), 0.01 off
   TR 0.59 r (0.061037, -0.027264, -0.120737), 0.00 off
   TR 0.59 l (0.077321, -0.008345, 0.286792), 0.02 off
   TR 0.61 r (0.033987, -0.015556, -0.103245), 0.02 off
   TR 0.61 l (0.082551, 0.01049, 0.280584), 0.04 off
   TR 0.62 r (0.008789, 0.001635, -0.075967), 0.03 off
   TR 0.62 l (0.083012, 0.029205, 0.278189), 0.04 off
   TR 0.63 r (-0.011167, 0.021775, -0.038508), 0.04 off
   TR 0.63 l (0.079881, 0.047398, 0.277658), 0.05 off
   TR 0.64 r (-0.02294, 0.042125, 0.006204), 0.05 off
   TR 0.64 l (0.073445, 0.064299, 0.277838), 0.05 off
   TR 0.65 r (-0.029755, 0.059984, 0.053177), 0.04 off
   TR 0.65 l (0.066631, 0.078344, 0.278081), 0.05 off
   TR 0.66 r (-0.03466, 0.07375, 0.099759), 0.04 off
   TR 0.66 l (0.061725, 0.088326, 0.278326), 0.05 off
   TR 0.68 r (-0.037427, 0.08281, 0.144309), 0.04 off
   TR 0.68 l (0.058959, 0.093771, 0.278571), 0.05 off
   TR 0.69 r (-0.038471, 0.087905, 0.185185), 0.04 off
   TR 0.69 l (0.057915, 0.095548, 0.278816), 0.05 off
   TR 0.70 r (-0.03941, 0.092302, 0.220746), 0.04 off
   TR 0.70 l (0.056976, 0.097062, 0.279059), 0.05 off
   TR 0.71 r (-0.040334, 0.096058, 0.249351), 0.04 off
   TR 0.71 l (0.056052, 0.098502, 0.279297), 0.05 off
   TR 0.72 r (-0.041236, 0.099027, 0.26936), 0.04 off
   TR 0.72 l (0.05515, 0.099857, 0.27953), 0.05 off
   TR 0.74 r (-0.04211, 0.101065, 0.27913), 0.04 off
   TR 0.74 l (0.054276, 0.101116, 0.279756), 0.05 off
   TR 0.75 r (-0.04295, 0.102269, 0.279973), 0.04 off
   TR 0.75 l (0.053435, 0.102269, 0.279972), 0.05 off
   TR 0.76 r (-0.043749, 0.103307, 0.280178), 0.04 off
   TR 0.76 l (0.052636, 0.103307, 0.280178), 0.05 off
   TR 0.77 r (-0.044502, 0.104221, 0.280368), 0.04 off
   TR 0.77 l (0.051884, 0.104221, 0.280368), 0.05 off
   TR 0.78 r (-0.045201, 0.104999, 0.280542), 0.05 off
   TR 0.78 l (0.051185, 0.104999, 0.280542), 0.05 off
   TR 0.80 r (-0.045841, 0.105634, 0.280697), 0.05 off
   TR 0.80 l (0.050544, 0.105634, 0.280697), 0.05 off
   TR 0.81 r (-0.046418, 0.106115, 0.280834), 0.05 off
   TR 0.81 l (0.049968, 0.106115, 0.280834), 0.05 off
   TR 0.82 r (-0.046924, 0.106434, 0.28095), 0.05 off
   TR 0.82 l (0.049461, 0.106434, 0.28095), 0.05 off
  [PASS] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.453 with nobody
  [PASS] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.453 with nobody
```

**test_getting_on, all rows:**
```
  [PASS] SPOT :: there is an open place by the stable -- (16.24188, 2.25, 49.39855)
  [PASS] BESIDE :: he gets on at once from her left -- after 1 ticks, side 1, longest step 0.058 m
  [PASS] BESIDE :: he gets on at once from her right -- after 1 ticks, side -1, longest step 0.054 m
  [PASS] ROUND :: from before her head he walks to her side and gets on -- 74 ticks, side 1, steps 0.043 and 0.054 m, 0.96 m from her at the nearest
  [PASS] ROUND :: from behind her he walks to her side and gets on -- 66 ticks, side 1, steps 0.042 and 0.054 m, 0.96 m from her at the nearest
  [PASS] SHUT :: her left walled up, he gets on from her right -- 83 ticks, side -1, longest step 0.054 m
  [PASS] MIND :: his own step ends the walk -- led true, mounted false
  [PASS] FIGHT :: a dodge while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 1.70 m along, longest step 0.279 m (a dodge on foot 0.300), hp 100 of 100
  [PASS] FIGHT :: a stroke while a foot is on the ground sets him free beside her -- at 0.31, free after 1 ticks, 0.00 m over the ground, busy true, then 0.00 m along, longest step 0.065 m (a dodge on foot 0.300), hp 100 of 100
  [PASS] FIGHT :: a blow while a foot is on the ground sets him free beside her -- at 0.31, free after 3 ticks, 0.02 m over the ground, busy true, then 0.00 m along, longest step 0.029 m (a dodge on foot 0.300), hp 88 of 100
  [PASS] FIGHT :: a dodge higher up brings him down again -- at 0.61, down after 10 ticks, longest step 0.086 m
  [PASS] AGAIN :: the key higher up brings him down again -- at 0.61, down after 10 ticks, longest step 0.088 m
  [PASS] PLANT :: without the walk he would glide -- longest step 0.153 m
GETTING ON: 13 checks, 0 failed
```

**test_valley_mounts 110 of 112.** PERF is the known row (119.7 us with others beside). SWING rows whole:
```
  [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.158
  [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.247
  [FAIL] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 0.05 m
  [PASS] SWING :: the mouse turns the view meanwhile, and from then on it is his — by hand 0.168 rad, afterwards 0.0000
  [PASS] SWING :: a blow ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: getting off ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: an open page ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: and closing the page does not start it again
  [PASS] SWING :: Reduce Camera Motion: the view is on her heading at once
  [PASS] SWING :: planted: a view that jumps is over the measure — 3.14 rad
```

**The SWING row is not chance:** 0.05 m is to the centimetre what GT3 has on mount2 (1225_171451); on the swing commits of noon (GT3, GT5) she went 3.15 to 3.88 m. So with forward held while he gets on, she no longer starts, on this branch.


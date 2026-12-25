# Result 1225_063624_motion-fps15-before_gt4 (final)
- branch: claude/prod-motion-ride; run on c1f8cea8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**The fault shows, as asked: at 15 frames a second the ride's rows are red on c1f8cea8e by the frame clock alone** (107 of 112). A frame holds four ticks here, so `_frames(240)` is sixteen seconds: she trots 6.4 m/s straight along 300 degrees, is at 10.8 m/s at (-87.9, 112.0), reaches the river at the end of the 136 m at tick 1763, in the middle of the sprint's own wait, and stands. "Gallops", "drains her stamina", "boom and FOV" and "carried at her speed" then read a halted horse. PERF (166 us) is red at any rate. The same commit without a fixed rate had those four green (RES_1225_062149_motion-ride_gt4, 111 of 112). The run after the mend (7707490c5) is GT3's.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_valley_mounts, 15 frames a second | --fixed-fps 15 | RED (exit 5) | 294 | 4.5 | 0 | 2829 | c1f8cea8 |

test_valley_mounts, 15 frames a second, the failing lines:
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 713 }
  [FAIL] TRACK from (10.2, 55.4) 300 degrees, 136 m clear; 0/443 (10.2, 55.4) 0.2 halt +0 ; 30/563 (4.6, 58.6) 6.2 trot +0 ; 60/683 (-6.8, 65.2) 6.3 trot +0 
  [FAIL] TRACK 90/803 (-17.8, 71.6) 6.4 trot +0 ; 120/923 (-28.8, 78.0) 6.2 trot +0 ; 150/1043 (-39.9, 84.3) 6.4 trot +0 ; 180/1163 (-50.9, 90.7) 6.4 trot +0 
  [FAIL] TRACK 210/1283 (-62.0, 97.1) 6.4 trot +0 ; 0/1403 (-73.0, 103.5) 6.6 trot +0 ; 30/1523 (-87.9, 112.0) 10.8 gallop +0 ; 60/1643 (-106.6, 122.8) 10.8 gallop +0 
  [FAIL] TRACK 90/1763 (-107.0, 123.1) 0.0 halt +0 water; 120/1883 (-107.0, 123.1) 0.0 halt +0 water; 150/2003 (-107.0, 123.1) 0.0 halt +0 water; 180/2123 (-107.0, 123.1) 0.0 halt +0 water
  [FAIL] TRACK 210/2243 (-107.0, 123.1) 0.0 halt +0 water
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 166.3 us, idle 10.1 us, live average 186.4 us
SUMMARY 107/112
```

test_valley_mounts, 15 frames a second, the lines asked for:
```
  [PASS] RIDE :: the camera pulls back in the saddle — 4.00 -> 5.00 m
  [PASS] RIDE :: the real forward key trots her — 6.40 m/s trot on_road=false
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 713 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [PASS] RIDE :: first person rides in the rider's head, above the saddle — eye (-107.4245, 0.425719, 123.3365) seat (-107.5476, -0.351475, 123.4076)
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 166.3 us, idle 10.1 us, live average 186.4 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 77 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```

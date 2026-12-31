# Result 1231_191922_motion-ride3-p4_gt8 (part, 1 to come, 20:00 UTC, by GT8)
- branch: claude/prod-motion-p4@37c17bf1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_ride_pose | PASS | 0 | 51 | 0 | 1 |
| test_ride_smooth | no verdict (killed) | 137 | 140 | 0 | 0 |

**test_ride_pose** (rc=0, 51 s)
```
SUMMARY 63/63
```

**test_ride_smooth** (rc=137, 140 s)
```
(tail)
  [PASS] LENS 60 a second, rough, canter: the lens 3.9 m/s2, 2.0, 17.9 cm
  [PASS] SEAT 60 a second, rough, canter: his hips 0.120 to 0.167 m over the saddle
  [PASS] RIDE 60 a second, rough, gallop (10.6 m/s): his hips 22.4 m/s2 at the sharpest, 9.0 all along, 31.9 cm up and down
  [PASS] LENS 60 a second, rough, gallop: the lens 5.8 m/s2, 2.4, 17.1 cm
  [PASS] SEAT 60 a second, rough, gallop: his hips 0.141 to 0.212 m over the saddle
  [PASS] EYE 60 a second, eye, trot: his eye goes 3.9 cm up and down, his hips 12.3
  [PASS] RUN 60 frames a second: 21 rides came back
/home/user/gt8/g.sh: line 8:  7566 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**Taken by GT8, 19:20 UTC: test_walk_smooth, test_ride_smooth, test_ride_pose.** What is not named here is free.


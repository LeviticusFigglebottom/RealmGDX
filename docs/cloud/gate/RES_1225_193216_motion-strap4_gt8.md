# Result 1225_193216_motion-strap4_gt8 (part, 6 to come, 19:39 UTC, by GT8)
- branch: claude/prod-motion-mount@70b9dff0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_ride_pose | **FAIL** | 1 | 41 | 0 | 1 |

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

**Taken by GT8, 19:36 UTC: test_ride_pose, test_getting_on, test_every_script_loads, test_valley_mounts, test_n_horse_e2e, test_valley_saddle, test_saddle_pass.** What is not named here is not mine.


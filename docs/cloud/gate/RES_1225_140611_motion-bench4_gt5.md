# Result 1225_140611_motion-bench4_gt5 (final, 14:21 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-25 14:06 UTC
- branch: claude/prod-motion-bench @ 5dbb5063; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ride_pose | PASS | 86 | 3.0 | 0 | 1 |
| test_at_ease | PASS | 487 | 3.1 | 0 | 0 |
| test_take_seat_e2e | PASS | 695 | 4.4 | 0 | 2 |
| test_tight_camera | PASS | 142 | 3.1 | 0 | 0 |



### test_take_seat_e2e: 12 lines
```
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
  [PASS] START :: a journey begins
  [PASS] SEAT :: he takes the seat -- table_0
  [PASS] SEAT :: and sits on it -- (0.0, 0.0, 0.0)
  [PASS] SEAT :: it is nobody else's -- player:0
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 25 buildings, clanfolk, mixed_forest
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the journey goes on
  [PASS] SAVE :: he stands beside the seat and not in it -- (-0.035999, 0.008231, -0.758499), wanted (-0.036434, 0.008224, -0.758247)
  [PASS] SAVE :: and can walk -- 2.09 m
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
```

# Result 1231_195516_weapons-places_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 6906f475; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_room_lens_places, test_whole_or_gone, 19:56 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens_places [--fixed-fps 60] | 6906f475 | **FAIL** rc=4 | 327 | 5.3 | 0 |

**test_room_lens_places [--fixed-fps 60]** @ 6906f475 (rc=4, 327 s)
```
  [FAIL] RP1 :: cottage: cut above the hips in 91 of 1311 ticks
  [FAIL] RP3 :: cottage: a wall nearer than 0.8 m in 17 %
  [FAIL] RP2 :: home: 6 changes, his own eyes 5 %
  [FAIL] RP1 :: flagon: cut above the hips in 69 of 2266 ticks
```

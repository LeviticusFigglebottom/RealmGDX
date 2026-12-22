# Result 1222_092339_worldgen-rooms
- branch: claude/prod-worldgen-rooms @ f3419da5b3956ef0571f3b8a15b4ebc78d0e14fb; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_house_room | **FAIL** (1 of 6 kinds, 120 homes) | 485 | direct res://world/settlement/tests/test_house_room.gd (not a row in run_godot_headless_ci.ps1) |

```
FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
SUMMARY 1 FAILED (120 homes)
```
Progress: 13 homes failing at 39e0530c, 8 at 3cb4b05c, now 2 (both imperial w3 cottages, the double bed's way under 0.9 m). Base: the test is new on this line, no base verdict.

- SCRIPT ERROR: 0; engine orphans: none reported

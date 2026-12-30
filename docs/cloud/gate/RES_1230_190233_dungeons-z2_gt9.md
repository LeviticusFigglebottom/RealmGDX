# Result 1230_190233_dungeons-z2_gt9 (part, 4 to come, by GT9)
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 19:07 UTC: test_country_rumours, test_life_dungeon_defeat, test_defeat_frame, test_sleep_frame, test_delve_settings, test_lord_bodies.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_rumours | e92107fb | pass | 372 | 5.0 | 0 |
| test_lord_bodies | e92107fb | **FAIL** rc=1 | 272 | 3.5 | 0 |

**test_lord_bodies** @ e92107fb (rc=1, 272 s)
```
  [FAIL] EVENT :: a clip his hall calls for never counts into how tall he is - 22 lords ["boss_barrow_king.json: guard", "boss_barrow_king.json: guard_walk", "boss_barrow_king.json: guard_side"]
SUMMARY 378 passed, 1 failed
```

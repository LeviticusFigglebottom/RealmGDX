# Result 1225_005743_dungeons-db-two6_gt3 (part, 1 to come, 03:55 UTC, by GT3)
- branch: claude/cloud-db-small @ e2397ce04; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_db_boss_duels.** Whoever takes one of these: name it in your RES file, and it leaves this list.

GT3 has the five suites of this request that nobody else runs. test_db_bosses_unit, test_room_blueprints, test_site_dungeon_plan and test_db_site_after are GT8's on the joined tree (e523e50cc, 1225_015909_dungeons).

**test_db_posts: one place, the geode.** PO3 "every one of 565 priced rooms holds a meant thing": 564 do, `bot_geode_deep_delve_t5_s1`, room L0R05, does not. So in a deep geode of tier 5, seed 1, the player pays for a side room (light, plate or a sleeper) and finds nothing meant in it. The row stands twice in the log, it is one fault. All other kinds, sizes and seeds are right, the plants are caught.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_history | PASS | 51 | 2.7 | 2 |
| test_db_posts | **red** | 765 | 3.3 | 2 |
| test_db_secret_search | PASS | 74 | 3.0 | 2 |
| test_site_secrets | PASS | 124 | 2.5 | 2 |

test_db_posts:
```
  [FAIL] PO3 every one of 565 priced rooms holds a meant thing -- ["bot_geode_deep_delve_t5_s1 L0R05"]
SUMMARY: 22/23 PASS, 1 FAIL (726445 ms)
```

# Result 1230_030417_creatures_gt5 (partial, 03:37 UTC, by GT5; 2 of 7)
- taken by GT5, 2026-12-30 03:06 UTC
- branch: claude/prod-creatures-fight @ fbd0a74b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 117 | 3.2 | 0 | 0 |
| test_db_trophy | **red** (exit 1) | 212 | 4.0 | 0 | 0 |

Still to come: test_db_lord_event, test_db_lord_roost, test_db_boss_bodies, test_lord_bodies, test_dungeon_watch

### test_db_trophy: failing lines
```
  [FAIL] TR10 pillar_troll: his thing is seen on him in the fight, and lies by him after
  [FAIL] TR2 barrow_king: a stand-in lies at the point while no figure draws it
  [FAIL] TR2 pillar_troll: a stand-in lies at the point while no figure draws it
```

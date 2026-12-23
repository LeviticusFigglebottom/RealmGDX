# Result 1223_134045_dungeons (part, 1 to come, 14:05 UTC, by GT8)
- branch: claude/prod-content@41313160; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 59 | 0 | 0 |
| loops_old | 0 | 52 | 0 | 0 |
| op_lint | 1 | 89 | 0 | 0 |
| test_site_content | 1 | 175 | 0 | 0 |
| test_site_dungeon_plan | 0 | 367 | 0 | 0 |

All 129 rows whole: `RES_1223_134045_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 59 s)
```
51 rows
```

**loops_old** (rc=0, 52 s)
```
51 rows
```

**op_lint** (rc=1, 89 s)
```
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
(tail)
            world/dungeons/site/site_mission.gd:253  +
            world/dungeons/site/site_mission.gd:311  -
            world/dungeons/site/site_mission.gd:311  <
op_lint: NO LOCK world/dungeons/db/db_boss_book.gd:31  data: _data is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: NO LOCK world/dungeons/db/site_judge.gd:30  data: _data is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: NO LOCK world/dungeons/db/site_judge.gd:30  data: _data_id is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: NO LOCK world/dungeons/site/site_dungeon_planner.gd:82  biome_family: _family_cache is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
```

**test_site_content** (rc=1, 175 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**test_site_dungeon_plan** (rc=0, 367 s)
```
SUMMARY: 109/109 PASS, 0 FAIL
```

test_site_dungeon_mission does not exist on this commit; no other suite has that name.

**op_lint: FAIL.** New open operators in what now runs on a worker:
```
op_lint: MORE  world/dungeons/site/site_dungeon_planner.gd::_occupants: 1, was 0
            world/dungeons/site/site_dungeon_planner.gd:385  ==
op_lint: MORE  world/dungeons/site/site_dungeon_planner.gd::to_json_safe: 7, was 0
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
            world/dungeons/site/site_dungeon_planner.gd:484  match on a name
op_lint: MORE  world/dungeons/site/site_dungeon_record.gd::from_dict: 1, was 0
            world/dungeons/site/site_dungeon_record.gd:40  not
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_boss_fits: 1, was 0
            world/dungeons/site/site_layouts.gd:606  !=
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_clear: 2, was 0
            world/dungeons/site/site_layouts.gd:1146  ==
            world/dungeons/site/site_layouts.gd:1146  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_fix_floors: 2, was 0
            world/dungeons/site/site_layouts.gd:990  ==
            world/dungeons/site/site_layouts.gd:992  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_goes_round: 2, was 0
            world/dungeons/site/site_layouts.gd:717  ==
            world/dungeons/site/site_layouts.gd:717  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_grade_ways: 4, was 0
            world/dungeons/site/site_layouts.gd:791  ==
            world/dungeons/site/site_layouts.gd:791  ==
            world/dungeons/site/site_layouts.gd:803  !=
            world/dungeons/site/site_layouts.gd:803  !=
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_line_up_boss: 3, was 0
            world/dungeons/site/site_layouts.gd:746  ==
            world/dungeons/site/site_layouts.gd:746  ==
            world/dungeons/site/site_layouts.gd:748  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_main_way: 2, was 0
            world/dungeons/site/site_layouts.gd:622  ==
            world/dungeons/site/site_layouts.gd:622  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::_reconnect: 2, was 0
            world/dungeons/site/site_layouts.gd:1059  ==
            world/dungeons/site/site_layouts.gd:1061  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::degree: 2, was 0
            world/dungeons/site/site_layouts.gd:413  ==
            world/dungeons/site/site_layouts.gd:413  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::dist_from: 2, was 0
            world/dungeons/site/site_layouts.gd:425  ==
            world/dungeons/site/site_layouts.gd:427  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::has_edge: 4, was 0
            world/dungeons/site/site_layouts.gd:141  ==
            world/dungeons/site/site_layouts.gd:141  ==
            world/dungeons/site/site_layouts.gd:141  ==
            world/dungeons/site/site_layouts.gd:141  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd.Lay::neighbours: 2, was 0
            world/dungeons/site/site_layouts.gd:159  !=
            world/dungeons/site/site_layouts.gd:163  !=
op_lint: MORE  world/dungeons/site/site_layouts.gd::_compound: 3, was 0
            world/dungeons/site/site_layouts.gd:1877  ==
            world/dungeons/site/site_layouts.gd:1878  ==
            world/dungeons/site/site_layouts.gd:1878  ==
op_lint: MORE  world/dungeons/site/site_layouts.gd::_lattice:lambda: 1, was 0
            world/dungeons/site/site_layouts.gd:1807  <
op_lint: MORE  world/dungeons/site/site_layouts.gd::_sewer_grid:lambda: 1, was 0
            world/dungeons/site/site_layouts.gd:2522  <
op_lint: MORE  world/dungeons/site/site_layouts.gd::_terraced: 1, was 0
            world/dungeons/site/site_layouts.gd:2683  !=
op_lint: MORE  world/dungeons/site/site_layouts.gd::_tiers_by_region:lambda: 2, was 0
            world/dungeons/site/site_layouts.gd:2837  <
            world/dungeons/site/site_layouts.gd:2837  ==
op_lint: MORE  world/dungeons/site/site_mission.gd::_edge_between: 4, was 0
            world/dungeons/site/site_mission.gd:368  ==
            world/dungeons/site/site_mission.gd:368  ==
            world/dungeons/site/site_mission.gd:368  ==
            world/dungeons/site/site_mission.gd:368  ==
op_lint: MORE  world/dungeons/site/site_mission.gd::_only_edge: 3, was 0
            world/dungeons/site/site_mission.gd:376  ==
            world/dungeons/site/site_mission.gd:376  ==
            world/dungeons/site/site_mission.gd:377  !=
op_lint: MORE  world/dungeons/site/site_mission.gd::_path_locks: 1, was 0
            world/dungeons/site/site_mission.gd:449  !=
op_lint: MORE  world/dungeons/site/site_mission.gd::apply: 9, was 0
            world/dungeons/site/site_mission.gd:18  -
            world/dungeons/site/site_mission.gd:34  !=
            world/dungeons/site/site_mission.gd:176  -
            world/dungeons/site/site_mission.gd:176  ==
            world/dungeons/site/site_mission.gd:180  >
            world/dungeons/site/site_mission.gd:202  ==
            world/dungeons/site/site_mission.gd:253  +
            world/dungeons/site/site_mission.gd:311  -
            world/dungeons/site/site_mission.gd:311  <
```
**test_site_content:** SC1 lacks as at 0e2da5ade, to the number: `own` everywhere (DB's half), riddles in 350 delves and 150 deep delves, families in 398 and 269, one deep delve without hidden. No ways are lacking. SC3 green.

loops.gd plain and with `-- old`: 51 LOOP lines each, whole in the rows file (first the plain run, then old).

**test_site_dungeon_plan: 109 of 109.** The too big dens and N2 of 9d3e7139 and 0e2da5ade are mended.



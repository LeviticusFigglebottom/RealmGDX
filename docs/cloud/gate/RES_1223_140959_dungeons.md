# Result 1223_140959_dungeons (final, 14:24 UTC, by GT8)
- branch: claude/prod-content@d58d66a6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 38 | 0 | 0 |
| op_lint | 1 | 86 | 0 | 0 |
| test_site_content | 1 | 164 | 0 | 0 |
| test_site_dungeon_plan | 0 | 442 | 0 | 0 |

All 46 rows whole: `RES_1223_140959_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 38 s)
```
19 rows
```

**op_lint** (rc=1, 86 s)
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

**test_site_content** (rc=1, 164 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**test_site_dungeon_plan** (rc=0, 442 s)
```
  [PASS] [G:barrow] planted: an open way beside lock lock0 is told
  [PASS] [G:beast_nest] planted: an open way beside lock lock0 is told
  [PASS] [G:catacomb] planted: an open way beside lock lock0 is told
  [PASS] [G:cave] planted: an open way beside lock lock0 is told
  [PASS] [G:crypt] planted: an open way beside lock lock0 is told
  [PASS] [G:cult_shrine] planted: an open way beside lock lock0 is told
  [PASS] [G:delve_hold] planted: an open way beside lock lock0 is told
  [PASS] [G:dragon_roost] planted: an open way beside lock lock0 is told
  [PASS] [G:fey_hollow] planted: an open way beside lock lock0 is told
  [PASS] [G:flooded_depth] planted: an open way beside lock lock0 is told
  [PASS] [G:haunted_manor] planted: an open way beside lock lock0 is told
  [PASS] [G:ice_cavern] planted: an open way beside lock lock0 is told
  [PASS] [G:insect_hive] planted: an open way beside lock lock0 is told
  [PASS] [G:lair] planted: an open way beside lock lock0 is told
  [PASS] [G:lava_depth] planted: an open way beside lock lock0 is told
  [PASS] [G:mine] planted: an open way beside lock lock0 is told
  [PASS] [G:oubliette] planted: an open way beside lock lock0 is told
  [PASS] [G:ruin_hideout] planted: an open way beside lock lock0 is told
  [PASS] [G:sewer] planted: an open way beside lock lock0 is told
  [PASS] [G:siege_tunnel] planted: an open way beside lock lock0 is told
  [PASS] [G:smugglers_cove] planted: an open way beside lock lock0 is told
  [PASS] [G:spire] planted: an open way beside lock lock0 is told
  [PASS] [G:sunken_temple] planted: an open way beside lock lock0 is told
  [PASS] [G:vault_library] planted: an open way beside lock lock0 is told
  [PASS] [G:warren] planted: an open way beside lock lock0 is told
SUMMARY: 134/134 PASS, 0 FAIL
```

**op_lint: FAIL,** 62 open operators in 24 functions, as at 41313160:
```
op_lint: MORE  world/dungeons/site/site_dungeon_planner.gd::_occupants: 1, was 0
            world/dungeons/site/site_dungeon_planner.gd:386  ==
op_lint: MORE  world/dungeons/site/site_dungeon_planner.gd::to_json_safe: 7, was 0
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
            world/dungeons/site/site_dungeon_planner.gd:485  match on a name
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

**test_site_content:** new and small, `ring` is lacking in 1 delve and 6 deep delves of 2100 plans; everything else lacks as before (own everywhere, riddles 350 and 150, families 398 and 269, hidden 1 deep delve). A plan takes 45 ms, the longest 1444. All 25 G: lines pass.

test_site_dungeon_plan: 134 of 134.



# Result 0101_130145_dungeons-truth_gt3 (part, 13 to come, 13:13 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 4de843922; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: places_table, test_db_bosses_unit, test_db_lord_sees__fights_8, test_db_lord_sheets__fights_8, test_every_script_loads, test_howe_rumour, test_lord_roofs, test_lord_rooms, test_site_composer, test_site_deal, test_site_made, test_site_presets, test_site_way_out.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has the whole of this list, on 4de8439222**; test_mouth_walks stands on RES_0101_095459 (a3896c308b) and is not run again, as the request allows.

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_judge | **red** | 162 | 3.5 | 1 |
| test_db_judge_live | **red** | 51 | 3.8 | 1 |

test_db_judge:
```
  [FAIL] [J5] of 840 plans none tells of what does not stand there; 192 name a piece of their room -- []
```

test_db_judge_live:
```
  [FAIL] [W5] what stands in the moment's room is told once, there only, and nothing that does not happen -- ||
```

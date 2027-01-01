# Result 0101_084528_dungeons-mound2_gt3 (part, 14 to come, 09:06 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 7b42c9286; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_barrow_end, test_boss_signs, test_db_lord_sees, test_db_lord_sheets, test_db_lord_told, test_db_lord_why, test_every_script_loads, test_first_looks, test_howe_rumour, test_rumours_journey, test_second_mouth_walked, test_site_found_way, test_site_second_mouth, test_site_ways_out.** Whoever takes one of these: name it in your RES file, and it leaves this list.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_barrow_mouth | PASS | 259 | 4.8 | 2 |
| test_mouth_walks | **red** | 618 | 3.7 | 1 |
| test_old_barrow | PASS | 124 | 4.1 | 1 |

test_mouth_walks:
```
  [FAIL] MW1 233 mouths of 6 countries, a step over 0.5 m on the way in: 23 ["seed 1 mine_adit/hold/1/highland/clanfolk/v6 (268, -1564): 0.69 m, 9.2 m before it", "seed 1 mine_adit/delve/3/arcane/hearthfolk/v6 (-2662, 2326): 0.56 m, 9.7 m before it", "seed 1 manor_steps/hold/2/temperate/imperial/v6 (-1608, 1656): 0.57 m, 6.3 m before it", "seed 2 warren_hole/delve/3/highland//v6 (294, -3652): 0.85
SUMMARY: 1 PASS, 1 FAIL
```

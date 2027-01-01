# Result 0101_132555_dungeons-moments4_gt3 (part, 8 to come, 14:55 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 3f15a77ef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: places_table, test_db_bosses_unit, test_db_loot_rules, test_db_loot_ten, test_site_deal, test_site_moments_played_kinds_gallery, test_site_moments_played_kinds_graves, test_site_moments_played_kinds_water.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Taken by GT3, the whole list, on 3f15a77efc: test_every_script_loads test_site_moments test_site_moments_played__kinds_graves test_site_moments_played__kinds_gallery test_site_moments_played__kinds_water test_db_posts test_db_loot_rules test_db_loot_ten test_site_deal test_db_bosses_unit places_table.**

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_posts | PASS | 819 | 4.5 | 2 |
| test_every_script_loads | PASS | 155 | 3.5 | 2 |
| test_site_moments | **red** | 161 | 4.2 | 2 |

test_site_moments:
```
  [FAIL] MO4 an older country has none; what is dealt goes through a save
SUMMARY: 6/7 PASS, 1 FAIL
```

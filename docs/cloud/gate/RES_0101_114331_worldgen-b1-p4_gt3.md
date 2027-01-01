# Result 0101_114331_worldgen-b1-p4_gt3 (part, 1 to come, 11:54 UTC, by GT3)
- branch: claude/prod-worldgen-five-try46-p4 @ d1a83fc61; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**superseded by 0101_115145_worldgen-c1-p4: d1a83fc611 does not compile.** test_towns_whole ran on it into 317,282 script errors, so its verdict says nothing:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'rect_seg_dist' in base 'GDScript'.   at: RegionSites._road_point (res://world/region/region_sites.gd:600)   156058 times
SCRIPT ERROR: Invalid call. Nonexistent function '_near_pt' in base 'GDScript'.   at: RegionSites._mouth_at (res://world/region/region_sites.gd:617)   156058 times
SCRIPT ERROR: Cannot call method 'lock' on a null value.   4976 times
```
**FINAL, nothing more runs here.**

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_towns_whole_only_dark_age_3_shattered_provinces_4_free_cities_2_old_empire_3 | **red** | 309 | 3.7 | 2 |

test_towns_whole_only_dark_age_3_shattered_provinces_4_free_cities_2_old_empire_3:
```
FAIL TW0 0 towns and cities in 4 journeys
test_towns_whole: FAIL (1)
[GT3: 317282 SCRIPT ERROR lines cut out of this log]
```

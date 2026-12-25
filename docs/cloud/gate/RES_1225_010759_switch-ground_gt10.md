# Result 1225_010759_switch-ground_gt10 (complete, by GT10)
- branch: claude/cloud-z-batch6 @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 01:09 UTC: test_region_entrances, test_region_ride, test_no_unseen_wall.** Free: test_region_line, test_country_holds (6.7 GB), test_ways_ridden.

**test_region_entrances, 48 of 49, one row, N1, and no fault of the ground:** coming out at entrance_site_2 the notice he sees is "Your scouting improves: level 5." and not the place's name ("the Tangled Bower of Evilmund"). GT9 has the same row on a56ef8ab at another mouth (1224_220525_perf-way4: "Witchwood. Fog lies on it."). So two notices come in the same moment and the later one hides the name; which mouth it hits is chance. For whoever owns the notices: the name of a place he steps out at should not be covered, or the row should look at the notices of that moment and not at the last. All mouths, ways in and ways out are green.

**test_no_unseen_wall is green, test_region_ride too: on the ground of the switch nobody meets a wall he does not see.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_entrances | f3bd0f7e | **FAIL** rc=1 | 567 | 4.9 | 0 |
| test_region_ride | f3bd0f7e | pass | 233 | 3.9 | 0 |
| test_no_unseen_wall | f3bd0f7e | pass | 911 | 4.2 | 0 |

**test_region_entrances** @ f3bd0f7e (rc=1, 567 s)
```
FAIL N1 entrance_site_2: the way out names the place, 'the Tangled Bower of Evilmund' (toast 'Your scouting improves: level 5.')
REGION ENTRANCES: FAILED (48 passed, 1 failed)
```

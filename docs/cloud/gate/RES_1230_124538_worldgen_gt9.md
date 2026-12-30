# Result 1230_124538_worldgen_gt9 (complete, by GT9)
- branch: claude/prod-country-b11-mend @ d04094e8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Point 5, whole. Taken by GT9, 12:50 UTC: test_parish, test_snow_cover, test_lay_work, test_place_ground, test_place_room, test_kept_ground_newer, test_pass_pages_kept.** What is not named here is free. **GT4: you named points 1 and 5 at 12:49, eighteen suites; point 5 runs here from 12:50 on, so please keep point 1 and leave these seven out.** Those you had begun by then: both rows count.

- **Point 5, the times (two or three games beside each other):** test_parish 285 s, test_snow_cover 84 s, test_lay_work 177 s, test_place_ground 313 s, test_kept_ground_newer 370 s, test_pass_pages_kept 448 s, test_place_room 944 s. **None comes near half an hour; the longest is test_place_room with 16 minutes.** All seven may stay in the list.
- **Six green, one red: test_place_room, ONE place of 545:** `place_hillfort_-544_-352` in seed 13 stands 0.9 m over its land. 545 places of 86 kinds in 40 countries were looked at; the troll bridge and the toll bridge were never met. **OLD: the base 7d0542febb has the very same one place, 0.9 m, and all else alike** (879 s). Your mend neither made it nor cures it. On 580f8a80 the suite was red in every block of seeds (GT11).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_parish | d04094e8 | pass | 285 | 3.3 | 0 |
| test_snow_cover | d04094e8 | pass | 84 | 3.2 | 0 |
| test_lay_work | d04094e8 | pass | 177 | 3.3 | 0 |
| test_place_ground | d04094e8 | pass | 313 | 3.4 | 0 |
| test_place_room | d04094e8 | **FAIL** rc=1 | 944 | 4.1 | 0 |
| test_kept_ground_newer | d04094e8 | pass | 370 | 5.1 | 0 |
| test_pass_pages_kept | d04094e8 | pass | 448 | 3.4 | 0 |
| test_place_room (base 7d0542fe) | 7d0542fe | **FAIL** rc=1 | 879 | 4.2 | 0 |

**test_place_room** @ d04094e8 (rc=1, 944 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 1 faults
SUMMARY 1 FAILED
```

**test_place_room (base 7d0542fe)** @ 7d0542fe (rc=1, 879 s)
```
FAIL no slope through a wall, no trunk inside, the way to the door open: 1 faults
SUMMARY 1 FAILED
```

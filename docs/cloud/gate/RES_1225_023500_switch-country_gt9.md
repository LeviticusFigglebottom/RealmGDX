# Result 1225_023500_switch-country_gt9 (part, 4 to come, by GT9)
- branch: claude/pc-country-on @ 5ab585d8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 2

**Taken by GT9, 02:23 UTC, on claude/pc-country-on 5ab585d8, REALM_REGION unset: test_quickload_lets_go, test_wild_road_party, test_wild_country_places, test_wild_country_nests, test_n_roles_e2e, test_home_land.** What is not named here is not mine.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_quickload_lets_go | 5ab585d8 | pass | 390 | 4.5 | 0 |
| test_wild_road_party | 5ab585d8 | **FAIL** rc=1 | 486 | 3.9 | 1 |

**test_wild_road_party** @ 5ab585d8 (rc=1, 486 s)
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
FAIL RP5 no SCRIPT ERROR on the walk  [["region_pager.gd:1622 RegionPager._drop_site_out Trying to assign invalid previously freed instance. "]]
```

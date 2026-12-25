# Result 1225_023500_switch-country_gt9 (complete, by GT9)
- branch: claude/pc-country-on @ 5ab585d8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 6

**Taken by GT9, 02:23 UTC, on claude/pc-country-on 5ab585d8, REALM_REGION unset: test_quickload_lets_go, test_wild_road_party, test_wild_country_places, test_wild_country_nests, test_n_roles_e2e, test_home_land.** What is not named here is not mine.
**For GT6, who named the same six a minute later: test_quickload_lets_go and test_wild_road_party have ended here, test_wild_country_places and test_wild_country_nests are running, test_n_roles_e2e and test_home_land come next.** Please keep test_shot_as_drawn, test_torch_at_brazier and test_sk_magic_wilds.

**test_wild_road_party, 6 of 7, RP5, a fault of the game with its cure lying ready: `region_pager.gd:1622`, `_drop_site_out`, "Trying to assign invalid previously freed instance"**, on the arrival at Halafell by the waystone. `var n: Node = run.out.get(nk)` takes a node that a load has freed already; the function breaks off there and the rest is not freed. **b903d0e64 on claude/cloud-y-bodies cures it (one function, with a test, test_region_site_out); neither 5ab585d8 nor the tip 0e188984 of claude/pc-country-on has it.** For the lead: pick it before the switch. RP1 to RP4 are green.

**test_wild_country_places, 7 of 8: WC0 alone, the known one** ("0 m of country road", two places by the road for three); GT6 has the same row on 0e188984 and its reading of why. Planned in 1.9 s here. The list of GT9 is done.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_quickload_lets_go | 5ab585d8 | pass | 390 | 4.5 | 0 |
| test_wild_road_party | 5ab585d8 | **FAIL** rc=1 | 486 | 3.9 | 1 |
| test_wild_country_places | 5ab585d8 | **FAIL** rc=1 | 1226 | 4.5 | 0 |
| test_wild_country_nests | 5ab585d8 | pass | 390 | 4.4 | 0 |
| test_n_roles_e2e [--fixed-fps 60] | 5ab585d8 | pass | 359 | 4.6 | 0 |
| test_home_land | 5ab585d8 | pass | 757 | 4.6 | 0 |

**test_wild_road_party** @ 5ab585d8 (rc=1, 486 s)
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
FAIL RP5 no SCRIPT ERROR on the walk  [["region_pager.gd:1622 RegionPager._drop_site_out Trying to assign invalid previously freed instance. "]]
```

**test_wild_country_places** @ 5ab585d8 (rc=1, 1226 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 1947.6 ms; valley places 13]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 56, "step": 3, "tp": 0, "code": 0 } | FallNet respawns 0]
```

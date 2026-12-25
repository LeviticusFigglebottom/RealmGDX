# Result 1225_023500_switch-country_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ 0e188984; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 9

Taken by GT6, 25 December 02:24 UTC, the nine nobody had named: test_wild_country_places, test_home_land, test_n_roles_e2e, test_wild_road_party, test_wild_country_nests, test_quickload_lets_go, test_shot_as_drawn, test_torch_at_brazier, test_sk_magic_wilds.

They run on 0e188984 (the tip of claude/pc-country-on), which has 5ab585d8 in it and besides only the cure of the rim, the finder of clear ground and two tests: nearer to what is turned on tonight. The country is on.

- **test_home_land is green:** old saves stand on their own ground on the candidate.
- **test_wild_country_places, 7 of 8, what a player does is all green:** he finds 7 places, the gallows hill has its own key again (WC4, red this afternoon: a camp stood on the same spot), the cairn is reached (WC6, red too), the farmstead sells; no script error, never through the ground. Red is only WC0, known and with U: the plan counts "0 m of country road" and so 2 places by the road where 3 are wanted.
- **The country's places take 1.8 to 4.5 s to plan now, 0.05 to 0.2 s before (for Y, U and perf).** From WC0's own line in every run on the hub: the eight on trees without Y's join say "4631 m of country road, planned in 51 to 197 ms"; the six with it (join8, the bodies, this candidate) say "0 m of country road, planned in 1775 to 4468 ms", 2130 ms here. So the same change lost the roads and made the plan slow; by the log of `wild_country.gd` the scenic planner of 23 and 24 December ("the whole land looked at before a bad spot is taken") is the likely place, not tried. It happens **once for a journey, not each day** (`_plan_country` keeps it by world and seed), so most likely under the loading card: some seconds more of loading rather than a stall in play. Read, not measured in the game.

- test_wild_road_party is green here on 0e188984; GT9 saw it red on 5ab585d8 by a freed object in `region_pager.gd:1622`. The code is the same on both, so that is chance here and no cure: b903d0e6, which GT9 names, is still wanted.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_country_places | 0e188984 | **FAIL** rc=1 | 1112 | 4.5 | 0 |
| test_home_land | 0e188984 | pass | 654 | 4.7 | 0 |
| test_n_roles_e2e [--fixed-fps 60] | 0e188984 | pass | 269 | 4.6 | 0 |
| test_wild_road_party | 0e188984 | pass | 421 | 4.0 | 0 |
| test_wild_country_nests | 0e188984 | pass | 273 | 4.6 | 0 |
| test_quickload_lets_go | 0e188984 | pass | 299 | 4.6 | 0 |
| test_shot_as_drawn | 0e188984 | pass | 281 | 4.3 | 0 |
| test_torch_at_brazier | 0e188984 | pass | 100 | 4.2 | 0 |
| test_sk_magic_wilds | 0e188984 | pass | 797 | 4.6 | 0 |

**test_wild_country_places** @ 0e188984 (rc=1, 1112 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 2130.2 ms; valley places 13]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 56, "step": 3, "tp": 0, "code": 0 } | FallNet respawns 0]
```

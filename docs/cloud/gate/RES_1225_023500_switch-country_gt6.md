# Result 1225_023500_switch-country_gt6 (part, 7 to come, by GT6)
- branch: claude/pc-country-on @ 0e188984; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 7 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

Taken by GT6, 25 December 02:24 UTC, the nine nobody had named: test_wild_country_places, test_home_land, test_n_roles_e2e, test_wild_road_party, test_wild_country_nests, test_quickload_lets_go, test_shot_as_drawn, test_torch_at_brazier, test_sk_magic_wilds.

They run on 0e188984 (the tip of claude/pc-country-on), which has 5ab585d8 in it and besides only the cure of the rim, the finder of clear ground and two tests: nearer to what is turned on tonight. The country is on.

- **test_home_land is green:** old saves stand on their own ground on the candidate.
- **test_wild_country_places, 7 of 8, what a player does is all green:** he finds 7 places, the gallows hill has its own key again (WC4, red this afternoon: a camp stood on the same spot), the cairn is reached (WC6, red too), the farmstead sells; no script error, never through the ground. Red is only WC0, known and with U: the plan counts "0 m of country road" and so 2 places by the road where 3 are wanted. One number to mind there: "planned in 2130 ms", 100 to 140 ms on the trees of 24 December (this box had two games beside); is that on the main thread, a player feels it once at the start.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_country_places | 0e188984 | **FAIL** rc=1 | 1112 | 4.5 | 0 |
| test_home_land | 0e188984 | pass | 654 | 4.7 | 0 |

**test_wild_country_places** @ 0e188984 (rc=1, 1112 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 2130.2 ms; valley places 13]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 56, "step": 3, "tp": 0, "code": 0 } | FallNet respawns 0]
```

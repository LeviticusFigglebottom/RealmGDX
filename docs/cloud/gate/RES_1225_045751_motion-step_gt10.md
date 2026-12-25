# Result 1225_045751_motion-step_gt10 (complete, by GT10)
- branch: claude/prod-motion-step @ d910abd4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 04:58 UTC: test_home_roads_ridden, test_hub_bridge_ridden, test_wild_country_places.** What is not named here is free.

**All 3 are done: test_home_roads_ridden and test_hub_bridge_ridden green; test_wild_country_places red in two rows, both known from the runs before on the country tree and not from the step's work:**
- **WC0:** 2 places along the roads where 3 are wanted (37 places in all). The same numbers as on cd8bfaac, 6957a2fb and be2cac2a.
- **WC4:** at gallows_hill the key goes to the wayside camp on the same spot, so no card opens (1 of 2; the farmstead is fine). The same line as before.
- The suite is green on 0b59c99d and e232b155 (worldgen), and d910abd4 does not have that work. Of its commits, 8401d04e "A wild place nothing in reach will hold is looked for down the road" is by its words the one for these places. Both rows should go when the two meet. No base run was made: the hub has these rows already.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_home_roads_ridden | d910abd4 | pass | 96 | 3.4 | 0 |
| test_hub_bridge_ridden | d910abd4 | pass | 96 | 3.4 | 0 |
| test_wild_country_places | d910abd4 | **FAIL** rc=1 | 508 | 4.1 | 0 |

**test_wild_country_places** @ d910abd4 (rc=1, 508 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 4631 m of country road (one per 2315 m of road; all places: one per 0.10 km2), planned in 104.3 ms; valley places 11]
FAIL WC4 country places met: prompt, E opens the card, a button changes something (planted fault: no change is caught)  [1 of 2 | wc:gallows_hill:352_10: '[@interact] Rest at the camp'   [] || wc:farmstead:476_170: '[@interact] Call at the farmstead' card:The farmstead help(ok)  ["purse 130 -> 135"]]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 45, "step": 1, "tp": 0, "code": 0 } | FallNet respawns 0]
```

# Result 1224_193057_country_gt6 (part, 1 to come, by GT6)
- branch: claude/pc-country-ground @ 8945d9a0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_overhaul_p4_valley_world, test_region_ride, test_wild_country_places, 19:32 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_ride | 8945d9a0 | pass | 183 | 3.7 | 0 |
| test_wild_country_places | 8945d9a0 | **FAIL** rc=1 | 518 | 3.7 | 0 |

**test_wild_country_places** @ 8945d9a0 (rc=1, 518 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 4631 m of country road (one per 2315 m of road; all places: one per 0.10 km2), planned in 134.7 ms; valley places 11]
FAIL WC4 country places met: prompt, E opens the card, a button changes something (planted fault: no change is caught)  [1 of 2 | wc:gallows_hill:352_10: '[@interact] Rest at the camp'   [] || wc:farmstead:476_170: '[@interact] Call at the farmstead' card:The farmstead help(ok)  ["purse 130 -> 135"]]
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "", "card": "", "pressed": "", "changed": [], "kind": "cairn", "dist": 82.2, "reach": 5.0, "radius": 1.6 }]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 45, "step": 1, "tp": 0, "code": 0 } | FallNet respawns 0]
```

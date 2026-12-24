# Result 1224_193057_country_gt6 (complete, by GT6)
- branch: claude/pc-country-ground @ 8945d9a0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_overhaul_p4_valley_world, test_region_ride, test_wild_country_places, 19:32 UTC. **What is not named here is free.**

**test_wild_country_places, 5 of 8, the same three rows as on cd8bfaac (GT4), so no chance:**
- WC0: only 2 places lie along the 4631 m of country road, 3 wanted (one per 2315 m); 37 places in all.
- WC4: at `gallows_hill` (352, 10) the prompt is "Rest at the camp", of the wayside camp `wayside:o:road_2:180:camp` beside it: two things stand on one spot, the camp takes the key and the gallows cannot be used. The farmstead is fine.
- WC6: he does not get to the nature lane's `cairn`: he ends 82 m from it, no prompt.
It was green before the joined ground (GT3, on 5ab9c11b with the country of that day). No SCRIPT ERROR, nobody fell through. test_region_ride is green.

**overhaul_p4_valley_world runs on the newer da4f449c (1224_194741_country) instead.**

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

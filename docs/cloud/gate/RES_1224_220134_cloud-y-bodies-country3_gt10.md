# Result 1224_220134_cloud-y-bodies-country3_gt10 (complete, by GT10)
- branch: claude/cloud-y-bodies-country @ a205dee8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT10, 22:03 UTC: test_nature, test_wild_country_places, test_wild_places_change, test_opening_g32_scene_gate** (test_nature was green on ecd31571).

**test_wild_country_places, 5 of 8. Three rows; WC3 is not red on the country tree, WC0 and WC4 are:**
- **WC4, the old fault with new words:** at gallows_hill the prompt reads "Climb gallows hill" now, but the key's target is still the wayside camp of road_2 (`wayside:o:road_2:180:camp`, 7.2 m), and with it E opens no card and changes nothing. So the prompt promises what the key does not do. The farmstead beside it is fine. (A first version of this note, 22:19 UTC, said the hill has the key; that was wrong.)
- **WC3: waterfall_grotto (from (8, -155), 81 m off, rightly hidden) is not found when he walks up to it either.** It is green on the country tree; the creatures' bodies had the same row in 1224_194022, where GT6 points to the body bodies/y/waterfall_grotto.gd.
- WC0 is the old one (2 places along the roads, 3 wanted; 39 places now). Two figures differ: it reckons "0 m of country road" (4631 m on the country tree) and the plan took 4468 ms (50 to 200 ms there); the second with three jobs beside, a number and no verdict.
WC6 (the cairn) is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_country_places | a205dee8 | **FAIL** rc=1 | 638 | 4.1 | 0 |
| test_wild_places_change | a205dee8 | pass | 494 | 3.9 | 0 |
| test_opening_g32_scene_gate | a205dee8 | pass | 153 | 5.2 | 0 |
| test_nature | a205dee8 | pass | 197 | 5.8 | 0 |

**test_wild_country_places** @ a205dee8 (rc=1, 638 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [39 country places { "site": 1, "road": 2, "hamlet": 2, "page": 16, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 4468.3 ms; valley places 13]
FAIL WC3 a country place behind a rise is not found from there; walked up to, it is (planted fault: ground ignored finds it)  [wp:waterfall_grotto from (8,-155) 81 m faced: { "seen": false, "why": "hidden" }, not found there; walked up: found false; ground ignored: { "seen": true, "why": "clear" }]
FAIL WC4 country places met: prompt, E opens the card, a button changes something (planted fault: no change is caught)  [1 of 2 | wc:gallows_hill:352_10: '[@interact] Climb gallows hill'   [] || wc:farmstead:476_170: '[@interact] Call at the farmstead' card:The farmstead help(ok)  ["purse 130 -> 135"]]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 47, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
```

# RES 1224_205607_cloud-y-join8_gt7
- **FINAL**, GT7, 2026-12-24 23:00 UTC. claude/cloud-y-join8 2d5f2a343. **Taken by GT7, 20:57 UTC: test_wild_country_places, test_wild_country_nests, test_wild_scenic_reach, test_wild_places_reach; 21:28 UTC: test_wild_places_change, test_onward_villages.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 3 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 5 suites.

- **WC0 is the ground's, not Y's:** two places by the road where three are wanted, the same 37 places as on claude/pc-country-ground cd8bfaac and 8945d9a0 (GT4, GT6). WC4 and WC6, red there, are green on join8. One oddity: the line says "0 m of country road" here, 4631 m there; Y may want to look.
- **WR4 and WR7 have one cause:** at the wolf den the prompt "Creep up to the wolf den" is up, E is pressed, and no card opens and no word is said ("withheld in the fight true, after it" the prompt). WR4 was to be mended on join6.
- **`test_onward_villages`: the bridge warden's toll card again**, as on next5: no answer, no waystone, then the test's own SCRIPT ERROR at line 445, after which it stands idle; I ended the idle run (rc -15 or 143), the verdict is that of the lines below. Green on claude/one 37ceeb025.

## Red
- `test_wild_places_reach` rc 1, 284 s, 0 SCRIPT ERROR, peak 3776 MB, 2 beside at start
    - FAIL WR4 the wolf den: the prompt is up where the explorer stood, and the act changes something  [[@interact] Creep up to the wolf den | ids [] |  | pins 7 -> 7 | warned false | at (120,137) 13 m from the place, d1 16:03, hp 100]
    - FAIL WR7 every prompt E answered opened its card or said its words (no act without words)  [["[@interact] Creep up to the wolf den ->  ()"]]
- `test_wild_country_places` rc 1, 1138 s, 0 SCRIPT ERROR, peak 4293 MB, 1 beside at start
    - FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 2777.2 ms; valley places 13]
- `test_onward_villages` rc -15, 1609 s, 1 SCRIPT ERROR, peak 4087 MB, 1 beside at start
    - FAIL VW1.a the road brings him to another town, in its own words  [Belorgard (, rich) d1 15:19: ~]
    - FAIL VW2.a nobody of the home town stands there or is on the HUD  [met ["Orin Hartley", "Marta Quillfeather", "Maelis Pryor", "Vela Ashcombe", "Dain Holloway", "Tessa Merrow", "Wendel Marsh", "Harl Tenpenny", "Odile Vane", "Ser Aldric", "Torwald Reed", "Garren Pike", "Lyra Fenwick", "Watchman Jory Wick", "Rowan Ash", "Edyth Barrow", "Goodwife Berta Lowe", "Nell Barrow", "Kit Marsh", "waiting comp_bram", "waiting comp
    - FAIL VW3.a the town's own  is met by the road, by keys  [? at (-9223372036854775808,-9223372036854775808) d1 15:24, HUD '', body at (-42.74354, 2.268514, 1.00019)]
    - FAIL VW5 F5 and F9: the answer, the town and its people are as saved  [{ "met": false, "regard": -4, "trouble": "gone", "choice": "gone", "day": 0, "told": false, "done": 1 } | { "met": false, "regard": 0, "trouble": "", "choice": "", "day": -1, "told": true, "done": 0 }]
    - FAIL VW2.b nobody of the home town stands there or is on the HUD  [met ["[@interact] Tally, Factor Maelis Pryor\'s horse", "[@interact] Constance, Ser Aldric of Belorgard\'s horse", "[@interact] Crumb, Caravaner Tessa Merrow\'s horse"] | there: Piema van Oudwold, Anneke Wobma, Sjoukje Baustra, Lysbet Fokstra, Hidmer Hidstra, Yttke ter Rietwold | 77 prompts | 'Uloholt']
    - FAIL VW6 two towns: other people, other words  [<null> / Trijn ter Kaarwold, shared [] |  | Trijn ter Kaarwold
    - FAIL VW8 some days on the same person tells what came of it, once  [Bridge-warden Edwin
    - SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_country_nests | 2d5f2a343 | pass | 321 | 4.3 | yes |
| test_wild_scenic_reach | 2d5f2a343 | pass | 304 | 4.1 | yes |
| test_wild_places_change | 2d5f2a343 | pass | 483 | 3.7 | yes |

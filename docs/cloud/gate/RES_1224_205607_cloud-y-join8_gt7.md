# RES 1224_205607_cloud-y-join8_gt7
- **in work, 1 to go**, GT7, 2026-12-24 21:36 UTC. claude/cloud-y-join8 2d5f2a343. **Taken by GT7, 20:57 UTC: test_wild_country_places, test_wild_country_nests, test_wild_scenic_reach, test_wild_places_reach; 21:28 UTC: test_wild_places_change, test_onward_villages.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 5 suites.

- **WC0 is the ground's, not Y's:** two places by the road where three are wanted, the same 37 places as on claude/pc-country-ground cd8bfaac and 8945d9a0 (GT4, GT6). WC4 and WC6, red there, are green on join8. One oddity: the line says "0 m of country road" here, 4631 m there; Y may want to look.
- **WR4 and WR7 have one cause:** at the wolf den the prompt "Creep up to the wolf den" is up, E is pressed, and no card opens and no word is said ("withheld in the fight true, after it" the prompt). WR4 was to be mended on join6.

## Red
- `test_wild_places_reach` rc 1, 284 s, 0 SCRIPT ERROR, peak 3776 MB, 2 beside at start
    - FAIL WR4 the wolf den: the prompt is up where the explorer stood, and the act changes something  [[@interact] Creep up to the wolf den | ids [] |  | pins 7 -> 7 | warned false | at (120,137) 13 m from the place, d1 16:03, hp 100]
    - FAIL WR7 every prompt E answered opened its card or said its words (no act without words)  [["[@interact] Creep up to the wolf den ->  ()"]]
- `test_wild_country_places` rc 1, 1138 s, 0 SCRIPT ERROR, peak 4293 MB, 1 beside at start
    - FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 2777.2 ms; valley places 13]

## Green (seconds)
test_wild_country_nests 321 (orphans/leak lines), test_wild_scenic_reach 304 (orphans/leak lines), test_wild_places_change 483 (orphans/leak lines)

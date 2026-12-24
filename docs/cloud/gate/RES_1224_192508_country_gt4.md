# Result 1224_192508_country_gt4 (final)
- branch: claude/pc-country-ground; run on cd8bfaac; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

Superseded by 1224_193057_country (8945d9a0): the two rows that had begun were let end, data_tools runs on the new sha only.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_border_walk_1 | - | PASS | 346 | 3.7 | 0 | 300 | cd8bfaac |
| test_wild_country_places | - | RED (exit 1) | 593 | 3.4 | 0 | 300 | cd8bfaac |

test_wild_country_places, the failing lines:
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 4631 m of country road (one per 2315 m of road; all places: one per 0.10 km2), planned in 142.1 ms; valley places 11]
FAIL WC4 country places met: prompt, E opens the card, a button changes something (planted fault: no change is caught)  [1 of 2 | wc:gallows_hill:352_10: '[@interact] Rest at the camp'   [] || wc:farmstead:476_170: '[@interact] Call at the farmstead' card:The farmstead help(ok)  ["purse 130 -> 135"]]
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "", "card": "", "pressed": "", "changed": [], "kind": "cairn", "dist": 82.4, "reach": 5.0, "radius": 1.6 }]
test_wild_country_places: 5/8 passed, 0 skipped
```

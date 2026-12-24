# Result 1224_224222_cloud-y-bodies-final_gt4 (final)
- branch: claude/cloud-y-bodies-country; run on e9cb4dfe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_nature: not run: green on a205dee8, nothing that reaches it changed** (since then the look's table has one more column for the weather and the valley world the council's room; world/nature is the same).

**test_wild_country_places, 6 of 8, the same two rows as on 61661e52 (1224_210459):**
- WC0: 2 places by a country road, the row wants 3 (39 places in all). The "0 m of country road" in its line is no fault of the plan: `valley_places.gd` now takes the plan from a kept copy and carries over only its time (`_country_kept.ms`), so the line's length is empty. The time is still **3.1 s** (0.14 s on cd8bfaac before the bodies): once a world, but it is felt if it is on the main thread.
- WC3: the waterfall grotto, hidden from (8, -155), is not found when he has walked up to it either. Its inside cannot be walked into (stand part 2), so its ground may be the cause of both.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_country_places | - | RED (exit 1) | 628 | 4.2 | 0 | 1415 | e9cb4dfe |
| data_tools | - | PASS | 1622 | 2.4 | 0 | - | e9cb4dfe |

test_wild_country_places, the failing lines:
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [39 country places { "site": 1, "road": 2, "hamlet": 2, "page": 16, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 3090.9 ms; valley places 13]
FAIL WC3 a country place behind a rise is not found from there; walked up to, it is (planted fault: ground ignored finds it)  [wp:waterfall_grotto from (8,-155) 81 m faced: { "seen": false, "why": "hidden" }, not found there; walked up: found false; ground ignored: { "seen": true, "why": "clear" }]
test_wild_country_places: 6/8 passed, 0 skipped
```

# Result 1224_194022_creatures (complete, by GT9)
- branch: claude/prod-creatures-bodies @ 99aa609e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 24 December 19:48 UTC, all of it.**

**test_place_bodies_walk, 135 of 139, the two old rows:** PW4 (round behind it) still does not arrive at dragon_skeleton (16.0, 0, -21.5) and mammoth_graveyard (15.5, 0, -16.5), with both seeds. They are the same places, at the same spots, as on 865b5600 (1224_185242). Everything else in the suite is green.

**test_wild_country_places, 7 of 8, points to the branch:** WC3 is red at wp:waterfall_grotto from (8, -155), 81 m off: rightly hidden from there, but "walked up: found false". On cb6bcc00, the tree before these bodies, the suite is green (row "base"), but there the test chose another place (sc:hay_cathedral, -89_347), so it is not the same place compared. The branch brings a new body for waterfall_grotto (bodies/y/waterfall_grotto.gd): look there first, does it hide the place from him who stands before it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | 99aa609e | pass | 149 | 2.7 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | 99aa609e | **FAIL** rc=1 | 109 | 2.6 | 0 |
| test_beast_places | 99aa609e | pass | 56 | 2.6 | 0 |
| test_beast_lairs | 99aa609e | pass | 40 | 2.7 | 0 |
| test_wild_nests | 99aa609e | pass | 46 | 2.5 | 0 |
| test_wild_places_data | 99aa609e | pass | 48 | 2.5 | 0 |
| test_wild_country_places | 99aa609e | **FAIL** rc=1 | 558 | 4.0 | 0 |
| test_wild_country_places (base) | cb6bcc00 | pass | 575 | 4.2 | 0 |

**test_place_bodies_walk [--fixed-fps 60]** @ 99aa609e (rc=1, 109 s)
```
FAIL PW4 dragon_skeleton 11 round behind it  [(16.0, 0.0, -21.5)]
FAIL PW4 dragon_skeleton 112 round behind it  [(16.0, 0.0, -21.5)]
FAIL PW4 mammoth_graveyard 11 round behind it  [(15.5, 0.0, -16.5)]
FAIL PW4 mammoth_graveyard 112 round behind it  [(15.5, 0.0, -16.5)]
```

**test_wild_country_places** @ 99aa609e (rc=1, 558 s)
```
FAIL WC3 a country place behind a rise is not found from there; walked up to, it is (planted fault: ground ignored finds it)  [wp:waterfall_grotto from (8,-155) 81 m faced: { "seen": false, "why": "hidden" }, not found there; walked up: found false; ground ignored: { "seen": true, "why": "clear" }]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 40, "step": 5, "tp": 0, "code": 0 } | FallNet respawns 0]
```

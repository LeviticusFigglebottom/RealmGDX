# Result 1225_102226_worldgen_gt3 (part, 1 to come, 12:45 UTC, by GT3)
- branch: claude/prod-worldgen-places @ 20e5aa621; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_place_bodies_stand.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_wild_country_nests does not get past its first row: the test asks for a number that is no longer kept.** `SCRIPT ERROR: Invalid access to property or key 'ms' ... test_wild_country_nests.gd:217` (`pl.wcn.stats["ms"]`): no WN row was judged, and the run would stand till the clock; GT3 stopped it. A copy with `stats.get("ms", -1.0)` runs as `with_the_line_mended`.

6 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_wild_country_nests.with_the_line_mended

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_settings | PASS | 356 | 3.2 | 2 |
| test_dungeon_roster | PASS | 546 | 3.5 | 2 |
| test_every_script_loads | PASS | 151 | 3.0 | 2 |
| test_place_ground | PASS | 241 | 3.1 | 3 |
| test_place_room | PASS | 584 | 3.7 | 2 |
| test_places_apart | **red** | 158 | 3.0 | 2 |
| test_wild_country_nests | **red** | 389 | 4.4 | 1 |
| test_wild_country_nests.with_the_line_mended | PASS | 409 | 4.7 | 1 |

test_places_apart:
```
FAIL PA2 none stands in a road or in water  [["seed 11 wc:fishing_weir:-58_-966: 1 of 5 in a road or water"]]
```

test_wild_country_nests:
```
SCRIPT ERROR: Invalid access to property or key 'ms' on a base object of type 'Dictionary'.
```

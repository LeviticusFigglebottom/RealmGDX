# Result 1225_101004_worldgen_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-kept-nine @ 29f563fe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

taken by GT6: suites test_country_settings (and with -- plant=unmarked), test_wild_country_nests, test_wild_country_places, test_region_lay, 10:12 UTC. **What is not named here is free.**

**test_country_settings: green, all six presets (223 s). With `plant=unmarked`: RED, as it must be (227 s), and for the right reason:** the journeys of `daggerfall_classic` (birch_hills, 6 dungeons) and `dark_age` (deepwood, 2 dungeons) open with other dungeons behind the same mouths, for instance site_5: `sunken_temple` / `temple_steps` now, `sink_pit` when it was begun. In the four other presets the plant changes nothing, so those four could not have told; two are enough for the row to bite.

Also taken, 11:07 UTC: test_dungeon_roster.

**Free for all again, 11:16 UTC (not begun here):** test_wild_country_places; test_dungeon_roster

**test_wild_country_nests: RED before its first row, no gate was judged.** `test_wild_country_nests.gd:217/218` reads `pl.wcn.stats["ms"]` and `stats["tried"]`; the script stops there ("Invalid access to property or key 'ms'"), the game then idles and I stopped it at 20 minutes (rc -15 is mine, not the clock's).
- Read in the code, not tried: `stats` is filled only by `WildCountryNests.plan()`. `valley_places.gd:288` takes the dens with `from_kept(...)` when the lay has already said them, and then `plan()` never runs and `stats` stays empty. The game itself is safe: `valley_places.gd:439` asks with `.get("ms", 0.0)`. So by this it is the test that needs the cure (`.get`), and its text "planned in … ms (tried …)" says nothing when the rows are kept ones.
- The rows themselves were there: elk shallows (516, -886), bear scree (-754, -544), moor hound tor (579, 469), each with animals. The suite was green on c9cbc260 (batch 9) in 502 s.
- After the cure the whole suite is still to be run; WN0 and what follows are unjudged.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_settings | 29f563fe | pass | 223 | 3.4 | 0 |
| test_wild_country_nests | 29f563fe | **FAIL** rc=-15 | 1206 | 4.6 | 1 |
| test_region_lay | 29f563fe | pass | 107 | 3.2 | 0 |
| test_country_settings -- plant=unmarked (planted_must_be_red) | 29f563fe | **FAIL** rc=1 | 227 | 3.4 | 0 |

**test_wild_country_nests** @ 29f563fe (rc=-15, 1206 s)
```
SCRIPT ERROR: Invalid access to property or key 'ms' on a base object of type 'Dictionary'.
```

**test_country_settings -- plant=unmarked (planted_must_be_red)** @ 29f563fe (rc=1, 227 s)
```
FAIL ["daggerfall_classic", 330762.0, "birch_hills", 0.0]: all 492 things of the country are what they were { "dungeon": 6 } [["dungeon:site_5", ["sinkhole", "sunken_temple", "temple_steps", 5.0, "55a06df2", "42f3a68f", "31522ed4"], ["sinkhole", "sunken_temple", "sink_pit", 5, "55a06df2", "42f3a68f", "31522ed4"]], ["dungeon:site_8", ["abandoned_mine", "siege_tunnel", "sap_head", 4.0, "19510d86", "0290b966", "744335c0"], ["abandoned_mine", "mine", "mine_adit", 4, "80e85f36", "f1596467", "d565b768"]], ["dungeon:site_9", ["abandoned_mine", "delve_hold", "hold_gate", 3.0, "11d1ce08", "6aab6af8", "
FAIL ["dark_age", 306158.0, "deepwood", 0.0]: all 368 things of the country are what they were { "dungeon": 2 } [["dungeon:site_1", ["ice_cave", "cave", "cave_mouth", 1.0, "b69ed088", "e8327eb8", "f4374141"], ["ice_cave", "ice_cavern", "ice_mouth", 1, "383db074", "fa81de1a", "a0071ad3"]], ["dungeon:site_1", ["ice_cave", "cave", "cave_mouth", 1.0, "b69ed088", "e8327eb8", "f4374141"], ["ice_cave", "ice_cavern", "ice_mouth", 1, "383db074", "fa81de1a", "a0071ad3"]]]
COUNTRY_SETTINGS: FAIL 2
```

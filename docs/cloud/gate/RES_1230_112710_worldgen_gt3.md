# Result 1230_112710_worldgen_gt3 (final, 12:09 UTC, by GT3)
- branch: claude/prod-country-b11 @ 1d6a9896d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Points 1, 2 and 3 are green on 1d6a9896d9.** **Point 4 is RED: 106 gates passed, 8 failed; seven of the eight are this join's, from four causes** (below). **shader_lint tests and check: green.**
- Journeys, seeds 5, 9, 11 and 1, country 3: 3 places each, 0 faults; all four planted faults told, in both runs. Told as OPEN, and nothing else: seed 5 hamlet_3 (4 stalls, 6 are the least); seed 9 hamlet_2 (inn b6 without a hitching rail; plot b65 bare; no paving 15 m inside the gate at (-580, -240)); seed 11 hamlet_1 (plot b29 bare; two wall pieces overlap at (298, -576)). They are the faults GT4 found on 908d1d16: known, not mended.
- test_village_ground default, seed 1 and seed 3 green, 0 SCRIPT ERROR (the Vector2 row is mended). seed 2 not run, as asked.

**Point 4, the Python gates: what must be mended before the join** (the trunk, cloud-z-r29 4d2c38e5bf, is clean in theme_lint, land_lint and test_list_guard, run here; it has no quarter_edges.json)
1. **theme_lint, tests and check: 4 T01.** 'alehouse' in `quarter.gd:722` (34aef7389a); 'parish' in `quarter.gd:148`, `settlement_city.gd:847`, `settlement_planner.gd:1417` (69b1544f01).
2. **land_lint, tests and check: 1 row.** `wild_country.gd:455` (c63762ad2a) names "temperate_meadow" itself; 435 and 437 are the two known ones. It must ask LandOf.
3. **mod_lint tests, test_spec_covers_every_open_data_file:** `data/world/quarter_edges.json` (50072c01dd) has no registry in packlib's spec, so no mod could change it: register it, or close it.
4. **test_list_guard, tests and check: 11 findings.**
   - G2, listed twice: test_post_rail, test_out_of_the_water, test_leap_out, test_quarter_edge (a list joined from two sides).
   - G5, in no list, so nobody runs them: test_kept_ground_newer, test_snow_cover, test_lay_work, test_pass_pages_kept, test_place_ground, test_place_room, test_parish.
- The eighth, audio_audit tests, is this box's: no scipy when it had its turn; 25 of 25 on this tree once it was there.
- GT4's own run of the gates (stopped before mod_lint) says the same as far as it went.


6 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1984 | 2.8 | 2 |
| test_every_script_loads | PASS | 143 | 3.0 | 1 |
| test_journey_countries.SEEDS_11_1 | PASS | 162 | 3.2 | 2 |
| test_journey_countries.SEEDS_5_9 | PASS | 165 | 3.2 | 1 |
| test_village_ground | PASS | 109 | 3.3 | 1 |
| test_village_ground_seed_1 | PASS | 114 | 3.3 | 1 |
| test_village_ground_seed_3 | PASS | 132 | 3.4 | 1 |

data_tools:
```
-- FAIL: audio_audit tests (1 s)
=================================== FAILURES ===================================
FAILED tools/theme_lint/tests/test_theme_lint.py::test_repo_baseline_holds - ...
-- FAIL: theme_lint tests (17 s)
-- FAIL: theme_lint check (no new hardcoded theme nouns/palettes) (5 s)
=================================== FAILURES ===================================
land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.
FAILED tools/land_lint/tests/test_land_lint.py::test_the_repo_holds - assert ...
-- FAIL: land_lint tests (3 s)
land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.
-- FAIL: land_lint check (one voice for the land) (3 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
-- FAIL: mod_lint tests (544 s)
=================================== FAILURES ===================================
FAILED tools/ci/test_list_guard/tests/test_test_list_guard.py::test_repo_is_clean
-- FAIL: test_list_guard tests (planted faults) (1 s)
-- FAIL: test_list_guard (every listed test can run and end) (0 s)
FAILED: audio_audit tests
FAILED: theme_lint tests
FAILED: theme_lint check (no new hardcoded theme nouns/palettes)
FAILED: land_lint tests
FAILED: land_lint check (one voice for the land)
FAILED: mod_lint tests
FAILED: test_list_guard tests (planted faults)
```

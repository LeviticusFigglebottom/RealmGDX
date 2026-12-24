# Result 1224_194741_country_gt3 (final, 20:34 UTC, by GT3)
- branch: claude/pc-country-ground @ da4f449c8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_we_water_unit, one row of 22, the same in two runs: next6's own, not the join's.** With the river at 1.0 she must find no way in at any of 16 places; at one she does. The same row is red on next6 c1294f9b alone.

**data_tools: 98 of 108 gates green; of the ten red ones four are my box's (4 below), six are real, all of the join (next6 meets the country's lints):**

1. **land_lint** (the check stands on the country's side only, c1294f9b has none): next6's code names a land without asking LandOf: audio/world/places_rule.gd:136, audio/world/sound_facts.gd:21, people/town_world.gd:103, scenes/valley/living_valley.gd:1067, scenes/valley/valley_session.gd (climate 3, was 2; meadow 6, was 5; lines 532, 543, 559; 223, 549, 552, 563, 1611, 4123).
2. **save_audit:** game/world/region/tools/plant_list.gd::_run (line 16) writes a file and has no row in docs/SAVES.md (worldgen's 4539f920).
3. **mod_lint** (its tests and the parity check): tools/mod_lint's expected.json is stale, the wild fauna's entries now carry `biome` and `species_from`: `python3 tools/mod_lint/tests/gen_expected.py` once, if that change is meant.
4. Not the tree's: audio_audit, audio_synth, level_audit and music_synth were red here only because this box had no scipy: audio_audit is green with it (25 of 25), and so are the other three, as the rows with_scipy show. **For the other runners: `pip install scipy` before data_tools of a tree with next6 in it.**

8 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: test_inn_hour, test_inn_town, test_region_safety

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1792 | 2.4 | 3 |
| data_tools_audio_synth_tests.with_scipy | PASS | 151 | 2.3 | 3 |
| data_tools_level_audit.with_scipy | PASS | 306 | 2.2 | 3 |
| data_tools_music_synth_tests.with_scipy | PASS | 221 | 0.8 | 3 |
| test_hub_bridge_ridden | PASS | 189 | 3.2 | 2 |
| test_inn_hour | PASS | 98 | 4.1 | 3 |
| test_inn_town | PASS | 314 | 4.9 | 3 |
| test_region_safety | PASS | 591 | 4.2 | 3 |
| test_we_start_season | PASS | 55 | 2.4 | 2 |
| test_we_water_unit | **red** | 182 | 3.4 | 2 |
| test_we_water_unit.on_next6_c1294f9b | **red** | 159 | 3.4 | 2 |
| test_we_water_unit.run2 | **red** | 242 | 3.5 | 2 |

data_tools:
```
=================================== FAILURES ===================================
FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
-- FAIL: save_audit tests (19 s)
--check FAILED: 1 problem(s) in docs/SAVES.md
-- FAIL: save_audit mapping (--check docs/SAVES.md) (13 s)
-- FAIL: audio_audit tests (0 s)
=================================== FAILURES ===================================
land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.
FAILED tools/land_lint/tests/test_land_lint.py::test_the_repo_holds - assert ...
-- FAIL: land_lint tests (4 s)
land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.
-- FAIL: land_lint check (one voice for the land) (3 s)
-- FAIL: audio_synth kit tests (1 s)
-- FAIL: level_audit (made sounds held to data/audio/mix.json) (0 s)
-- FAIL: music_synth tests (instruments, composition, files) (1 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_expected_fixture_is_current
-- FAIL: mod_lint tests (483 s)
-- FAIL: mod_lint parity fixture --check (0 s)
FAILED: save_audit tests
FAILED: save_audit mapping (--check docs/SAVES.md)
FAILED: audio_audit tests
FAILED: land_lint tests
FAILED: land_lint check (one voice for the land)
FAILED: audio_synth kit tests
```

test_we_water_unit:
```
FAIL H river at 1.0: no way in for her at 15 of 16 places; from the middle she comes out everywhere (caught at [])
```

test_we_water_unit.on_next6_c1294f9b:
```
FAIL H river at 1.0: no way in for her at 15 of 16 places; from the middle she comes out everywhere (caught at [])
```

test_we_water_unit.run2:
```
FAIL H river at 1.0: no way in for her at 15 of 16 places; from the middle she comes out everywhere (caught at [])
```

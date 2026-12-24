# Result 1224_205607_cloud-y-join8_gt3 (final, 22:08 UTC, by GT3)
- branch: claude/cloud-y-join8 @ 2d5f2a343; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**data_tools: 105 of 109 gates green (scipy installed). The four red ones are two matters, both come with the country's tree da4f449c already (RES_1224_194741_country_gt3.md), one line is this join's:**

1. **land_lint:** a land named without asking LandOf: audio/world/places_rule.gd:136, audio/world/sound_facts.gd:21, people/town_world.gd:103, scenes/valley/living_valley.gd:1067, scenes/valley/valley_session.gd (climate 3, was 2; meadow 6, was 5). **New with join8: scenes/valley/n/valley_hands.gd:695.**
2. **mod_lint:** tools/mod_lint's expected.json is stale: `python3 tools/mod_lint/tests/gen_expected.py`, if `biome` and `species_from` in the wild fauna are meant.

save_audit, red on da4f449c for plant_list.gd, is green here.

Seconds of runs between 21:25 UTC and the end of test_town_crisis_matters are too low (their clock stood still while that suite was given time); the verdicts are not touched.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_opening_g32_scene_gate

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1416 | 2.5 | 2 |
| test_opening_g32_scene_gate | PASS | 151 | 5.1 | 3 |

data_tools:
```
=================================== FAILURES ===================================
land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.
FAILED tools/land_lint/tests/test_land_lint.py::test_the_repo_holds - assert ...
-- FAIL: land_lint tests (2 s)
land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.
-- FAIL: land_lint check (one voice for the land) (3 s)
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_expected_fixture_is_current
-- FAIL: mod_lint tests (444 s)
-- FAIL: mod_lint parity fixture --check (0 s)
FAILED: land_lint tests
FAILED: land_lint check (one voice for the land)
FAILED: mod_lint tests
FAILED: mod_lint parity fixture --check
```

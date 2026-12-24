# Result 1224_193057_country_gt4 (final)
- branch: claude/pc-country-ground; run on 8945d9a0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**data_tools on 8945d9a0: 93 of 104 on this box; seven red gates are real, with four causes. The other four (audio_audit tests, audio_synth tests, level_audit, music_synth tests) failed only because scipy was missing here; audio_audit is green with it (25 passed), the other three run again now.**

1. **save_audit (tests, mapping):** `game/world/region/tools/plant_list.gd::_run` (line 16) writes a file and has no row in docs/SAVES.md.
2. **land_lint (tests, check):** a land is named without asking LandOf: game/audio/world/places_rule.gd line 135 and sound_facts.gd line 21 (`meadow`), game/people/town_world.gd line 85 (`climate`).
3. **mod_lint (tests, parity fixture):** expected.json is stale: `python3 tools/mod_lint/tests/gen_expected.py` (the biomes have new fields, `species_from` among them).
4. **fork_drift:** docs/FORK_DRIFT.md is stale (2175 scripts in it, 2199 now); once after the last join.

datalint and signal_fit, red on 7b80328f, are green here. The newer da4f449c has next6 in it; GT3 runs data_tools there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_border_walk_1 | - | PASS | 352 | 3.7 | 0 | 300 | 8945d9a0 |
| data_tools | - | RED (exit 1) | 1041 | 2.1 | 0 | - | 8945d9a0 |

data_tools, the failing lines:
```
== summary (93/104 passed, 1039 s, reports in xdg/1224_193057_country_gt4__data_tools/out)
FAILED: fork_drift doc check (--no-git)
FAILED: save_audit tests
FAILED: save_audit mapping (--check docs/SAVES.md)
FAILED: audio_audit tests
FAILED: land_lint tests
FAILED: land_lint check (one voice for the land)
FAILED: audio_synth kit tests
FAILED: level_audit (made sounds held to data/audio/mix.json)
FAILED: music_synth tests (instruments, composition, files)
FAILED: mod_lint tests
FAILED: mod_lint parity fixture --check
```

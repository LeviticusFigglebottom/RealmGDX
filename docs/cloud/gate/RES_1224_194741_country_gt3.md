# Result 1224_194741_country_gt3 (part, 5 to come, 20:24 UTC, by GT3)
- branch: claude/pc-country-ground @ da4f449c8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_we_water_unit, one row of 22, the same in two runs: next6's own, not the join's.** With the river at 1.0 she must find no way in at any of 16 places; at one she does. The same row is red on next6 c1294f9b alone.

**data_tools: the real reds are of the join (next6 meets the country's lints):**

1. **land_lint** (the check stands on the country's side only, c1294f9b has none): next6's code names a land without asking LandOf: audio/world/places_rule.gd:136, audio/world/sound_facts.gd:21, people/town_world.gd:103, scenes/valley/living_valley.gd:1067, scenes/valley/valley_session.gd (climate 3, was 2; meadow 6, was 5; lines 532, 543, 559; 223, 549, 552, 563, 1611, 4123).
2. **save_audit:** game/world/region/tools/plant_list.gd::_run (line 16) writes a file and has no row in docs/SAVES.md (worldgen's 4539f920).
3. audio_audit, audio_synth, level_audit and music_synth were red here only because this box had no scipy: audio_audit is green with it (25 of 25), the other three run again as rows of their own. **For the other runners: `pip install scipy` before data_tools of a tree with next6 in it.**

4 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_inn_hour, test_inn_town

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hub_bridge_ridden | PASS | 189 | 3.2 | 2 |
| test_inn_hour | PASS | 98 | 4.1 | 3 |
| test_inn_town | PASS | 314 | 4.9 | 3 |
| test_we_start_season | PASS | 55 | 2.4 | 2 |
| test_we_water_unit | **red** | 182 | 3.4 | 2 |
| test_we_water_unit.on_next6_c1294f9b | **red** | 159 | 3.4 | 2 |
| test_we_water_unit.run2 | **red** | 242 | 3.5 | 2 |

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

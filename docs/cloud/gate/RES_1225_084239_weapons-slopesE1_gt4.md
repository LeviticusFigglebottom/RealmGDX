# Result 1225_084239_weapons-slopesE1_gt4 (part, 09:26 UTC, 6 to come)
- branch: claude/prod-living-waters; run on 4e18eaf3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**Free for whoever has room:** test_town_variants, test_built_waters, test_built_waters_weather, test_water_query_wired, test_we_water_unit, test_rig, test_swim_and_needs, test_every_script_loads. GT4 runs the first eight.

**test_old_jetty, two rows red, both J2 in plate (45 kg): the new stoop does not reach him.** They are the rows of 4507ce3b (GT10) again, the numbers alike to a few centimetres: from (-62.5, 30.2) he is back 1.6 m after three seconds, stands at (-63.2, 29.7) after 8 and is still there, at (-63.2, -2.5, 30.8), 68 s later; from (-61.9, 29.6) he does not come back at all (0.0 m) and ends at (-63.8, -3.0, 29.7), half a metre lower. So the step of the bed it was made for is not what holds him, or the stoop is not taken there (not traced). In cloth both rows are green, ashore by the open corner in 6.8 and 6.5 s; J1 whole, the plant too.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_old_jetty | --fixed-fps 60 | RED (exit 1) | 523 | 3.9 | 0 | 1414 | 4e18eaf3 |
| test_out_of_the_water | - | RED (exit -15) | 80 | 3.9 | 0 | - | 4e18eaf3 |

test_old_jetty, the failing lines:
```
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.85, -2.2, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.2, -2.5, 30.8)
  [FAIL] J2 :: 45 kg, under the boards at (-61.9, 29.6), pressed home at (-61.91, -2.5, 29.67): 0.0 m back in three seconds, at (-62.0, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.8, -3.0, 29.7)
SUMMARY test_old_jetty: 2 failed
```

test_out_of_the_water, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

To come: test_post_rail, test_river_fall, test_region_callers, test_region_pages, test_settlement_dress, test_yard_animals

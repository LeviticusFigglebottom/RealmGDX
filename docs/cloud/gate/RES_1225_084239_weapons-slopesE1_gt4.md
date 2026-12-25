# Result 1225_084239_weapons-slopesE1_gt4 (part, 09:25 UTC, 7 to come)
- branch: claude/prod-living-waters; run on 4e18eaf3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Free for whoever has room:** test_town_variants, test_built_waters, test_built_waters_weather, test_water_query_wired, test_we_water_unit, test_rig, test_swim_and_needs, test_every_script_loads. GT4 runs the first eight.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_old_jetty | --fixed-fps 60 | RED (exit 1) | 523 | 3.9 | 0 | 1414 | 4e18eaf3 |

test_old_jetty, the failing lines:
```
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.85, -2.2, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.2, -2.5, 30.8)
  [FAIL] J2 :: 45 kg, under the boards at (-61.9, 29.6), pressed home at (-61.91, -2.5, 29.67): 0.0 m back in three seconds, at (-62.0, 29.7) after 8.0, ashore by the open corner 68.0 s later at (-63.8, -3.0, 29.7)
SUMMARY test_old_jetty: 2 failed
```

To come: test_out_of_the_water, test_post_rail, test_river_fall, test_region_callers, test_region_pages, test_settlement_dress, test_yard_animals

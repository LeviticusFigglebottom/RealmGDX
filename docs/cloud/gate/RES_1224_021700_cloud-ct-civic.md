# Result 1224_021700_cloud-ct-civic (part, 17:47 UTC, 18 to come)
- branch: claude/cloud-ct-civic (asked at a64c2505); run on 214b4d29; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

Runs on 214b4d29, tests only against a64c2505. The three crisis rows stand in RES_1224_030000_cloud-ct-civic2.md.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_data_packs | - | RED (exit 1) | 120 | 2.7 | 0 | - | 214b4d29 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='33d908c7'
```

To come: test_every_script_loads, test_panel_models, test_z_belorgard_fit, test_z_first_hour, test_quickload_lets_go, test_town_towns_journey, test_town_city_walk, test_town_every_house, test_town_joins_a, test_town_joins_b, test_town_three_days, test_town_home_country, test_press_every_button, test_ledger_as_player, test_m_collectors_live, test_life_property, test_life_factions, overhaul

## Rows of the session before (23 and 24 Dec)
- branch: claude/cloud-ct-civic @ a64c2505; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wayside_model | - | PASS | 3 | 0 | 0 | - | a64c2505 |


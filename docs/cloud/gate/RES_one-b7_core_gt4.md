# Result one-b7_core_gt4 (part, 05:05 UTC, 30 to come)
- branch: claude/pc-country-b7; run on b9474058; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

Nobody asked: this fills the gaps between requests, beside GT7's `RES_one-b7_core`, from the bottom of the core list: suites whose own file changed since their last green row (seen.py). Requests go first.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_upland_unit | - | PASS | 91 | 2.9 | 0 | - | b9474058 |
| test_n_bread_eases_e2e | --fixed-fps 60 | RED (exit 2) | 217 | 4.2 | 0 | 1414 | b9474058 |
| test_n_band_e2e | - | RED (exit 1) | 397 | 4.2 | 0 | 1414 | b9474058 |

test_n_bread_eases_e2e, the failing lines:
```
  [FAIL] BE03 :: while it is dear and falls the keeper has a word for it -- on 0 of 5 such days
  [FAIL] BE07 :: whenever a ruler's grain is on the road the keeper tells of it -- 9 days with a cart on the road
```

test_n_band_e2e, the failing lines:
```
  [FAIL] PLACES :: every place, nest and ground stands where the world cleared for it (18) -- not cleared: ["country_elk_shallows", "country_bear_scree"]
```

To come: test_n_week_e2e, test_n_rv_plots_e2e, test_n_weave_e2e, test_n_family_e2e, test_n_family_unit, test_n_home_e2e, test_n_hunt_e2e, test_n_copper_ahead, test_n_land_unit, test_m12_structure_registry_planner_coverage, test_db_loot_reach, test_db_boss_duels, test_valley_site_dungeon_mount, test_settlement_people, test_region_plan, test_vault_way_up, test_hamlet_people_names, test_prop_collision, test_ws9_census_valley, test_z_stations_purse, test_z_audit2, test_map_truth, test_z_e_rule, test_map_stall, test_story_play_wild, test_story_play_guilds, test_story_play_faith, test_story_play_crown, test_story_bots, t_bread_card (GT4 trial: the bread test printing the card)

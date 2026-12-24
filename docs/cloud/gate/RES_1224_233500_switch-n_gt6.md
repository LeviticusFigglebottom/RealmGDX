# Result 1224_233500_switch-n_gt6 (part, 15 to come, by GT6)
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **10 pass, 2 red, 15 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 17

taken by GT6, 23:30 UTC, begun at once: the first twelve, test_n_land_e2e to test_n_tavern_e2e. The rest follows here by dozens; **whoever is free may take from the bottom, test_n_month_e2e upward: name them in your RES.**

REALM_REGION is unset, so the open country is on. A row marked (country_off) is the same suite on the same sha with REALM_REGION=0.

23:50 UTC, begun as slots come free: test_n_fix_barrel_dog, test_n_weave_e2e, test_n_healer_e2e, test_n_time_e2e, test_n_siege_look_e2e, test_n_cards_e2e, test_n_rv_words_e2e, test_n_rv_plots_e2e, test_n_band_e2e, test_n_audit2_e2e, test_n_fights_e2e, test_n_wading_e2e, test_n_week_e2e

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_land_e2e | d7bfed25 | pass | 219 | 4.3 | 0 |
| test_n_angling_e2e [--fixed-fps 60] | d7bfed25 | pass | 309 | 4.2 | 0 |
| test_n_hunt_e2e [--fixed-fps 60] | d7bfed25 | **FAIL** rc=3 | 197 | 4.3 | 0 |
| test_n_needs_e2e | d7bfed25 | pass | 243 | 4.2 | 0 |
| test_n_cold_e2e [--fixed-fps 60] | d7bfed25 | pass | 396 | 4.0 | 0 |
| test_n_home_e2e | d7bfed25 | pass | 213 | 4.9 | 0 |
| test_n_home_inside_e2e [--fixed-fps 60] | d7bfed25 | pass | 348 | 4.7 | 0 |
| test_n_water_rules | d7bfed25 | pass | 100 | 4.1 | 0 |
| test_n_water_e2e | d7bfed25 | **FAIL** rc=1 | 388 | 4.6 | 0 |
| test_n_family_unit | d7bfed25 | pass | 108 | 3.7 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | d7bfed25 | pass | 269 | 4.4 | 0 |
| test_n_hunt_e2e (country_off) [--fixed-fps 60] | d7bfed25 | pass | 147 | 4.2 | 0 |

**test_n_hunt_e2e [--fixed-fps 60]** @ d7bfed25 (rc=3, 197 s)
```
  [FAIL] HU02 :: a grazing deer hit once falls, and E dresses it -- 46 beasts; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
  [FAIL] HU03 :: a deer hit on the run goes on, and falls some way off, where it is found -- 13 m off; You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown's Greenwood it was Cedric of Selibrook's game all the same.
  [FAIL] HU04 :: killed, they do not stand there again after a load; their days over, they do -- ["1099511627872", "1099511627873"] of 72 beasts
```

**test_n_water_e2e** @ d7bfed25 (rc=1, 388 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.40 m from his body
```

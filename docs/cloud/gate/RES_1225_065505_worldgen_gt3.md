# Result 1225_065505_worldgen_gt3 (final, 07:31 UTC, by GT3)
- branch: claude/prod-worldgen-kept-nine @ e45374def; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_place_bodies_stand need not wait: it ran by halves on 8f74893d3, the batch 9 this join stands on, RES_1225_060804_z-b9-stand_gt3.md (hermit_cottage, nomad_camp, hillfort, battlefield red, all of them batch 8's). A run here is worth it only for what the join changes.

GT3 has every_script_loads, save_released_formats, region_switch_released, owned_places and home_land: **all five GREEN on e45374def**, no SCRIPT ERROR (home_land 949 s, peak 4.9 GB).

5 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land, test_owned_places, test_region_switch_released

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 175 | 3.0 | 1 |
| test_home_land | PASS | 949 | 4.9 | 1 |
| test_owned_places | PASS | 403 | 4.6 | 1 |
| test_region_switch_released | PASS | 432 | 4.8 | 1 |
| test_save_released_formats | PASS | 91 | 3.0 | 1 |

# Result 1225_205119_final-g-gt9_gt9 (complete, by GT9)
- branch: claude/cloud-z-final @ 4efd5919; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **10 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT9, 20:58 UTC: test_controls_remap_journey, test_controls_remap_page, test_map_country, test_pages_new_day, test_place_bodies, test_sk_magic_saves, test_text_fit_largest, test_we_underfoot, test_wild_places_change, test_wild_places_data.** What is not named here is free.

**Two things about this head, 4efd5919d (looked up in git, 20:59 UTC):** (1) `f1d0b415` (claude/cloud-gt9-cardrows, one line of game/tests/life/life_journey.gd) is **not** in it. So test_town_life_journey will be red there in TJ5a and stop with a SCRIPT ERROR, whoever has it: the test's fault, proved on 23883a83 (24 of 24 with the line), no fault of the game. (2) Interface's map `d4e02e4da` is **not** in it either; the answer that it closes (RES_1225_map_close_gt9) came at 20:58, after the join.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_controls_remap_journey | 4efd5919 | pass | 156 | 4.6 | 0 |
| test_controls_remap_page | 4efd5919 | pass | 100 | 3.3 | 0 |
| test_map_country | 4efd5919 | pass | 291 | 5.0 | 0 |
| test_pages_new_day | 4efd5919 | pass | 132 | 4.2 | 0 |
| test_place_bodies | 4efd5919 | pass | 838 | 3.6 | 0 |
| test_sk_magic_saves | 4efd5919 | pass | 574 | 5.2 | 0 |
| test_text_fit_largest | 4efd5919 | pass | 82 | 3.3 | 0 |
| test_we_underfoot | 4efd5919 | pass | 124 | 4.5 | 0 |
| test_wild_places_change | 4efd5919 | pass | 624 | 5.1 | 0 |
| test_wild_places_data | 4efd5919 | pass | 38 | 3.2 | 0 |


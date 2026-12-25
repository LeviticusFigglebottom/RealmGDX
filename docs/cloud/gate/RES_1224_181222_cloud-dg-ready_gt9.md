# Result 1224_181222_cloud-dg-ready_gt9 (complete, by GT9)
- branch: claude/cloud-dg-batch3 @ 41a963b4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **17 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 101; leak or orphan lines: 23

**Taken by GT9, 03:47 UTC, from where DG asks to begin: test_n_home_e2e, test_n_month_e2e, test_ws7_economy, test_region_safety, test_walk_round_live, test_m_warband_live, test_valley_fire_crew, test_valley_spell_matter, test_save_released_formats, test_life_law.** On the tip of claude/cloud-dg-batch3, 41a963b4 (DG's own newer suites and a merge on top of f9614ccd). seen.py: RUN, all ten. And, 04:04 UTC, the rest but one: test_m6_integrated, test_key_as_told, test_hud_layout, test_controls_remap_page, test_release_readiness, test_b5_second_theme_journey, test_out_of_the_water, test_region_sweep, test_home_land. Free: test_z_belorgard_fit.

**test_n_month_e2e, 10 of 11, MO08:** "he has a share in the cart, and some of it came home": 30 out, 0 home. The base DG names, claude/cloud-z-batch3 6c03a839, gives no answer: the game does not compile there ("Could not resolve class VaultJourney, because of a parser error"; row "base"). On claude/pc-country-on 4d04747b GT6 has the suite green. A second run here gives the very same row (row "again"), so it is no chance: DG or N please.

**test_region_sweep, one row red, known and cured elsewhere:** the kept town furniture is 6.2 MB of the 5 allowed. This branch has worldgen's 5d4d5455 (every plot dressed) and not yet 85cb80fd, which bounds it (3.0 MB there, green). It mends itself with the next merge of the country; nothing of DG's.

**All of what GT9 took has ended: green but for these two rows** (test_z_belorgard_fit is free).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_home_e2e | 41a963b4 | pass | 227 | 4.8 | 0 |
| test_n_month_e2e [--fixed-fps 60] | 41a963b4 | **FAIL** rc=1 | 339 | 4.2 | 0 |
| test_ws7_economy | 41a963b4 | pass | 187 | 4.5 | 0 |
| test_region_safety | 41a963b4 | pass | 422 | 4.6 | 0 |
| test_walk_round_live | 41a963b4 | pass | 215 | 4.1 | 0 |
| test_m_warband_live | 41a963b4 | pass | 191 | 4.4 | 0 |
| test_valley_fire_crew | 41a963b4 | pass | 62 | 3.1 | 0 |
| test_valley_spell_matter | 41a963b4 | pass | 58 | 3.1 | 0 |
| test_save_released_formats | 41a963b4 | pass | 50 | 3.0 | 0 |
| test_life_law | 41a963b4 | pass | 522 | 4.5 | 0 |
| test_n_month_e2e (base) [--fixed-fps 60] | 6c03a839 | **FAIL** rc=1 | 38 | 2.9 | 101 |
| test_m6_integrated | 41a963b4 | pass | 50 | 3.0 | 0 |
| test_key_as_told | 41a963b4 | pass | 251 | 4.2 | 0 |
| test_hud_layout | 41a963b4 | pass | 38 | 3.0 | 0 |
| test_controls_remap_page | 41a963b4 | pass | 92 | 3.1 | 0 |
| test_release_readiness | 41a963b4 | pass | 315 | 5.7 | 0 |
| test_b5_second_theme_journey | 41a963b4 | pass | 128 | 3.8 | 0 |
| test_out_of_the_water | 41a963b4 | pass | 1487 | 4.2 | 0 |
| test_region_sweep | 41a963b4 | **FAIL** rc=1 | 755 | 4.1 | 0 |
| test_home_land | 41a963b4 | pass | 1028 | 4.8 | 0 |
| test_n_month_e2e (again) [--fixed-fps 60] | 41a963b4 | **FAIL** rc=1 | 313 | 4.3 | 0 |

**test_n_month_e2e [--fixed-fps 60]** @ 41a963b4 (rc=1, 339 s)
```
  [FAIL] MO08 :: he has a share in the cart, and some of it came home -- 30 out, 0 home
```

**test_n_month_e2e (base) [--fixed-fps 60]** @ 6c03a839 (rc=1, 38 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "VaultJourney", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```

**test_region_sweep** @ 41a963b4 (rc=1, 755 s)
```
FAIL what is made once and kept stays within its bounds, MB: houses 0.3, houses' solid shapes 3.2, plants' boxes 4.9, set pieces of the woods 0.1, town furniture 6.2; over: town furniture 6.2 of 5
REGION SWEEP: 1 FAILED
```

**test_n_month_e2e (again) [--fixed-fps 60]** @ 41a963b4 (rc=1, 313 s)
```
  [FAIL] MO08 :: he has a share in the cart, and some of it came home -- 30 out, 0 home
```

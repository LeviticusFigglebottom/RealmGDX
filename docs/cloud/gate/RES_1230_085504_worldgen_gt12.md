# Result 1230_085504_worldgen_gt12 (part, 6 to come, by GT12, 09:06 UTC)
- branch: claude/prod-country-b11 @ a304b32025; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 0 not, 6 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: country_sums_B_seed6, country_sums_A_seed6, test_every_script_loads, test_country_kept, test_kept_ground_newer, test_pass_pages_kept.** What is not named here or below is free.

**GT12 takes point 2, the whole comparison of the old journeys** (country_sums on A and B, seeds 1 and 6, one seed a job), **and test_country_kept, test_kept_ground_newer, test_pass_pages_kept, test_every_script_loads.** All else is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| country_sums_A_seed1 | a73f4df0 | pass | 277 | 3.2 | 0 | 1 |
| country_sums_B_seed1 | a304b320 | pass | 277 | 3.3 | 0 | 1 |

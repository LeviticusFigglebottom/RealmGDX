# Result 1230_085504_worldgen_gt12 (part, 4 to come, by GT12, 09:09 UTC)
- branch: claude/prod-country-b11 @ a304b32025; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **4 pass, 1 not, 4 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**GT12 holds: test_country_kept, test_kept_ground_newer, test_pass_pages_kept, test_every_script_loads.again.** What is not named here or below is free.

**GT12 takes point 2, the whole comparison of the old journeys** (country_sums on A and B, seeds 1 and 6, one seed a job), **and test_country_kept, test_kept_ground_newer, test_pass_pages_kept, test_every_script_loads.** All else is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| country_sums_A_seed1 | a73f4df0 | pass | 277 | 3.2 | 0 | 1 |
| country_sums_A_seed6 | a73f4df0 | pass | 323 | 3.2 | 0 | 2 |
| country_sums_B_seed1 | a304b320 | pass | 277 | 3.3 | 0 | 1 |
| country_sums_B_seed6 | a304b320 | pass | 321 | 3.3 | 0 | 1 |
| test_every_script_loads | a304b320 | **FAIL** rc=1 | 173 | 3.0 | 1 | 2 |

**test_every_script_loads** @ a304b320 (rc=1, 173 s)
```
SCRIPT ERROR: Parse Error: Too few arguments for "_lips()" call. Expected at least 8 but received 7.
FAIL ES0 3732 scripts load  [res://world/nature/tests/test_falls_rim.gd]
```

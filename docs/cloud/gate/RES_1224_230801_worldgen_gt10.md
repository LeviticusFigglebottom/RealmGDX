# Result 1224_230801_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-country @ 85cb80fd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 23:09 UTC: test_every_script_loads, test_dress_countries, test_n_home_e2e, test_n_land_e2e**, the four nobody had named (seen.py: RUN three times; every_script_loads LOOK, a named sha with 43 game files changed).

**test_n_home_e2e, 58 of 59, not this commit's:** SHOP "the price cannot go under the band" stops at 3 while the band's low end is 2 (town's price 8, band 2 to 32). GT7 has the same row red on next6 (1224_180801_cloud-y-join6_b), and next6 c1294f9b is in this branch. For N or Z. Everything about the home itself (table, hearth, bed, what stands where) is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 85cb80fd | pass | 171 | 2.5 | 0 |
| test_dress_countries | 85cb80fd | pass | 183 | 2.8 | 0 |
| test_n_home_e2e | 85cb80fd | **FAIL** rc=1 | 239 | 4.2 | 0 |
| test_n_land_e2e | 85cb80fd | pass | 245 | 4.0 | 0 |

**test_n_home_e2e** @ 85cb80fd (rc=1, 239 s)
```
  [FAIL] SHOP :: the price cannot go under the band -- 3
```

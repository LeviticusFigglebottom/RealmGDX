# Result 1224_230801_worldgen_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-worldgen-country @ 85cb80fd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 23:09 UTC: test_every_script_loads, test_dress_countries, test_n_home_e2e, test_n_land_e2e**, the four nobody had named (seen.py: RUN three times; every_script_loads LOOK, a named sha with 43 game files changed).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 85cb80fd | pass | 171 | 2.5 | 0 |
| test_dress_countries | 85cb80fd | pass | 183 | 2.8 | 0 |
| test_n_home_e2e | 85cb80fd | **FAIL** rc=1 | 239 | 4.2 | 0 |

**test_n_home_e2e** @ 85cb80fd (rc=1, 239 s)
```
  [FAIL] SHOP :: the price cannot go under the band -- 3
```

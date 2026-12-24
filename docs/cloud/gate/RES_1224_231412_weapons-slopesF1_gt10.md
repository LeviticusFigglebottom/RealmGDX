# Result 1224_231412_weapons-slopesF1_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-living-waters @ f134390f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 23:15 UTC: test_every_script_loads, test_we_ice_e2e, test_n_water_e2e, test_z_belorgard_fit, test_valley_load_stress** (seen.py: RUN, all five).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_ice_e2e | f134390f | pass | 271 | 4.2 | 0 |
| test_n_water_e2e | f134390f | **FAIL** rc=1 | 398 | 4.4 | 0 |
| test_every_script_loads | f134390f | pass | 138 | 2.7 | 0 |

**test_n_water_e2e** @ f134390f (rc=1, 398 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.35 m from his body
```

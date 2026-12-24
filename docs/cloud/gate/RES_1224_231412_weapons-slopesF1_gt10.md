# Result 1224_231412_weapons-slopesF1_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ f134390f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

**Taken by GT10, 23:15 UTC: test_every_script_loads, test_we_ice_e2e, test_n_water_e2e, test_z_belorgard_fit, test_valley_load_stress** (seen.py: RUN, all five).

**test_n_water_e2e, 59 of 60, not the living water's:** SADDLE "and the steel is in him", 0.35 m from his body (0.30 allowed). It is next6's old row (c1294f9b: 0.39 m; b8ece370: 0.46 m in test_valley_saddle), and claude/prod-motion-ride has it mended ("A rider's blade strikes the man", 67e29b01; the suite is green there, GT5 in 1224_222820); that commit is not in this branch. Every row about water is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_ice_e2e | f134390f | pass | 271 | 4.2 | 0 |
| test_n_water_e2e | f134390f | **FAIL** rc=1 | 398 | 4.4 | 0 |
| test_z_belorgard_fit | f134390f | pass | 799 | 4.0 | 0 |
| test_every_script_loads | f134390f | pass | 138 | 2.7 | 0 |
| test_valley_load_stress | f134390f | pass | 181 | 3.7 | 0 |

**test_n_water_e2e** @ f134390f (rc=1, 398 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.35 m from his body
```

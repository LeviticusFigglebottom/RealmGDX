# Result 1230_160133_slopes-free4_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-slopes-falls @ 867459ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 1 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 16:07 UTC: test_work_free, test_falls_footing, test_plant_bodies, test_slip_out, test_ledge.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_plant_bodies [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 678 | 3.2 | 0 |
| test_slip_out [--fixed-fps 60] | 867459ee | pass | 227 | 3.2 | 0 |

**test_plant_bodies [--fixed-fps 60]** @ 867459ee (rc=1, 678 s)
```
FAIL PB1 no body reaches more than 0.15 m past what is drawn solid: ["serac 0.15", "serac_tall 0.22"]
FAIL PB6 of 192 walks at them none ends held fast: ["hoodoo from side 0"] (only with a jump: [])
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 3 fails
```

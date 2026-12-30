# Result 1230_160133_slopes-free4_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-slopes-falls @ 867459ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 2 red at the first run, 3 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 16:07 UTC: test_work_free, test_falls_footing, test_plant_bodies, test_slip_out, test_ledge.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_work_free [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 670 | 5.1 | 0 |
| test_plant_bodies [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 678 | 3.2 | 0 |
| test_slip_out [--fixed-fps 60] | 867459ee | pass | 227 | 3.2 | 0 |
| test_ledge | 867459ee | pass | 84 | 3.4 | 0 |

**test_work_free [--fixed-fps 60]** @ 867459ee (rc=1, 670 s)
```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.63654470443726, 8.50235939025879, 0.31532192230225, 0.71605324745178, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL WF1 a townsman gets out of 7 of 9 notches [8.89585113525391, 8.48994827270508, 1.63654470443726, 8.50235939025879, 8.48995399475098, 0.71605324745178, 8.49465560913086, 8.48994445800781, 0.71501737833023]; planted, without it 3 of them hold him
FAIL WF2 a townsman stays in the cleft whose lip is 7 m up [11.0926647186279, 11.6760787963867, 0.71621042490005], highest [6.47423553466797, 7.43079376220703, 0.0]; without it [11.0926647186279, 11.6760787963867, 0.71621042490005]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
test_work_free: 6 FAILED
```

**test_plant_bodies [--fixed-fps 60]** @ 867459ee (rc=1, 678 s)
```
FAIL PB1 no body reaches more than 0.15 m past what is drawn solid: ["serac 0.15", "serac_tall 0.22"]
FAIL PB6 of 192 walks at them none ends held fast: ["hoodoo from side 0"] (only with a jump: [])
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 3 fails
```

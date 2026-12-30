# Result 1230_153016_slopes-wf_gt11b (whole, 16:50 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ a7e630f3c2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 15:31 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_ledge | a7e630f3c2 | pass | 81 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | a7e630f3c2 | pass | 127 | 3.0 | 0 | 0 | 2 |
| test_slip_out | a7e630f3c2 | pass | 231 | 3.0 | 0 | 0 | 2 |
| test_work_free | a7e630f3c2 | no verdict: stopped by the clock after 1500 s | 1500 | 4.5 | 0 | 0 | 2 |
| test_work_free (run 2, beside 2) | a7e630f3c2 | killed (memory?) | 1911 | 4.7 | 0 | 0 | 2 |

### test_work_free, run 1: no verdict: stopped by the clock after 1500 s (exit -9)
```
FAIL WF1 a player gets out of 5 of 9 notches [8.89585113525391, 0.31512469053268, 1.48151886463165, 8.50235939025879, 0.31532192230225, 0.75992184877396, 8.49465560913086, 0.31523513793945, 1.5699018239975]; planted, without it 6 of them hold him
FAIL WF2 a player stays in the cleft whose lip is 3.2 m up [8.48189163208008, 0.31516647338867, 0.71638906002045]
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48151886463165, 8.50235939025879, 8.48995399475098, 0.75992184877396, 8.49465560913086, 8.48994445800781, 1.5699018239975]; planted, without it 3 of them hold him
FAIL WF2 a townsman stays in the cleft whose lip is 3.2 m up [9.45904159545898, 9.76314163208008, 0.71785408258438]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
--- last lines
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
```

### test_work_free, run 2: killed (memory?) (exit -9)
```
FAIL WF1 a player gets out of 5 of 9 notches [8.89585113525391, 0.31512469053268, 1.48151886463165, 8.50235939025879, 0.31532192230225, 0.75992184877396, 8.49465560913086, 0.31523513793945, 1.5699018239975]; planted, without it 6 of them hold him
FAIL WF2 a player stays in the cleft whose lip is 3.2 m up [8.48189163208008, 0.31516647338867, 0.71638906002045]
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48151886463165, 8.50235939025879, 8.48995399475098, 0.75992184877396, 8.49465560913086, 8.48994445800781, 1.5699018239975]; planted, without it 3 of them hold him
FAIL WF2 a townsman stays in the cleft whose lip is 3.2 m up [9.45904159545898, 9.76314163208008, 0.71785408258438]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
--- last lines
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
```

test_work_free needs more than 1500 s on this box (the first run was cut by my clock; the second I stopped after 38 minutes, when 1230_163601_slopes-free5 asked it on a newer commit). The FAIL lines of the first run are true readings.

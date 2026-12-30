# Result 1230_153016_slopes-wf_gt6 (complete, by GT6)
- branch: claude/prod-slopes-falls @ a7e630f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_work_free, test_every_script_loads, test_slip_out, test_ledge, 15:31 UTC. **What is not named here is free.**

**test_work_free on a7e630f3:** cut by the clock at 1500 s in WF3, with seven rows red before that: WF1 a player gets out of 5 of 9 notches and a townsman out of 8 of 9; WF2 a player and a townsman get out of the cleft whose lip is 3.2 m up, where they should stay; WF3 barrow, crypt and sewer are each "0 times against its walls", so nothing was pressed there and the row could not say anything. Not run on: a newer commit of the branch, 4feddf4f, is with GT7.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_work_free [--fixed-fps 60] | a7e630f3 | **CUT at 1501 s** | 1501 | 4.8 | 0 |
| test_every_script_loads | a7e630f3 | pass | 132 | 3.2 | 0 |
| test_slip_out [--fixed-fps 60] | a7e630f3 | pass | 267 | 3.2 | 0 |
| test_ledge | a7e630f3 | pass | 84 | 3.4 | 0 |

**test_work_free [--fixed-fps 60]** @ a7e630f3 (rc=-9, 1501 s)
```
FAIL WF1 a player gets out of 5 of 9 notches [8.89585113525391, 0.31512469053268, 1.48151886463165, 8.50235939025879, 0.31532192230225, 0.75992184877396, 8.49465560913086, 0.31523513793945, 1.5699018239975]; planted, without it 6 of them hold him
FAIL WF2 a player stays in the cleft whose lip is 3.2 m up [8.48189163208008, 0.31516647338867, 0.71638906002045]
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48151886463165, 8.50235939025879, 8.48995399475098, 0.75992184877396, 8.49465560913086, 8.48994445800781, 1.5699018239975]; planted, without it 3 of them hold him
FAIL WF2 a townsman stays in the cleft whose lip is 3.2 m up [9.45904159545898, 9.76314163208008, 0.71785408258438]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
... last lines:
FAIL WF1 a player gets out of 5 of 9 notches [8.89585113525391, 0.31512469053268, 1.48151886463165, 8.50235939025879, 0.31532192230225, 0.75992184877396, 8.49465560913086, 0.31523513793945, 1.5699018239975]; planted, without it 6 of them hold him
ok   WF1 planted: without it a player is held
FAIL WF2 a player stays in the cleft whose lip is 3.2 m up [8.48189163208008, 0.31516647338867, 0.71638906002045]
FAIL WF1 a townsman gets out of 8 of 9 notches [8.89585113525391, 8.48994827270508, 1.48151886463165, 8.50235939025879, 8.48995399475098, 0.75992184877396, 8.49465560913086, 8.48994445800781, 1.5699018239975]; planted, without it 3 of them hold him
ok   WF1 planted: without it a townsman is held
FAIL WF2 a townsman stays in the cleft whose lip is 3.2 m up [9.45904159545898, 9.76314163208008, 0.71785408258438]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
```

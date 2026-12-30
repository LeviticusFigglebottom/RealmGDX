# RES 1230_153336_slopes-free3_gt7
- **FINAL**, GT7, 2026-12-30 16:44 UTC. claude/prod-slopes-falls 4feddf4f0. **Taken by GT7, 15:34 UTC: test_work_free, test_falls_rim, test_falls_footing, test_plant_bodies.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **Ended at 16:09 UTC for the newer 867459ee7 (1230_160133), which others have.** `test_falls_footing` and `test_plant_bodies`: **not run** here. `test_falls_rim` still runs, as the new request does not name it.
- `test_work_free` on 4feddf4f0: stopped after 23 minutes, **no verdict**; it had got as far as the dungeons of WF3. Its lines till then (four of the seven "FAIL" are about the way out itself, three about walls that were never touched, "0 times against its walls"):

```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.65416920185089, 8.50235939025879, 0.31532192230225, 0.71605324745178, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
ok   WF1 planted: without it a player is held
FAIL WF2 a player stays in the cleft whose lip is 3.2 m up [8.48189163208008, 0.31516647338867, 0.71638906002045]
FAIL WF1 a townsman gets out of 7 of 9 notches [8.89585113525391, 8.48994827270508, 1.65416920185089, 8.50235939025879, 8.48995399475098, 0.71605324745178, 8.49465560913086, 8.48994445800781, 0.71631997823715]; planted, without it 3 of them hold him
ok   WF1 planted: without it a townsman is held
FAIL WF2 a townsman stays in the cleft whose lip is 3.2 m up [9.45904159545898, 9.76314163208008, 0.71785408258438]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
```

  A notch holds a player in 5 of 9 cases with the cure and in 6 without it, and a townsman in 2 against 3; out of the cleft with the lip 3.2 m up a player gets in one case of three and a townsman in two, where the row wants them held in all.

## Red
- `test_work_free` rc -15, 1369 s, 0 SCRIPT ERROR, peak 4663 MB, 0 beside at start
    - FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.65416920185089, 8.50235939025879, 0.31532192230225, 0.71605324745178, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
    - FAIL WF2 a player stays in the cleft whose lip is 3.2 m up [8.48189163208008, 0.31516647338867, 0.71638906002045]
    - FAIL WF1 a townsman gets out of 7 of 9 notches [8.89585113525391, 8.48994827270508, 1.65416920185089, 8.50235939025879, 8.48995399475098, 0.71605324745178, 8.49465560913086, 8.48994445800781, 0.71631997823715]; planted, without it 3 of them hold him
    - FAIL WF2 a townsman stays in the cleft whose lip is 3.2 m up [9.45904159545898, 9.76314163208008, 0.71785408258438]
    - FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
    - FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
    - FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_falls_rim | 4feddf4f0 | pass | 129 | 4.4 | 0 |

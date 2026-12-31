# Result 1231_174524_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-measure @ 2365d66c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_measure_fight_d, test_measure_fight_e, test_measure_fight_f (all of it), 17:46 UTC. Every FAIL MEASURE line stands uncut below.

**d (`new`) and e (`new+torch`) are the same fight:** all eight runs agree in seconds, health, hits, blows taken and swings, and so do the fight_log lines of every run, but for the word `torch` in the policy's name. The vrykolakas fight does not change by the torch as it is measured here. Whether the torch does nothing against him, or never comes into his hand in this tool, I have not looked into.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_fight_d [--fixed-fps 60] | 2365d66c | pass | 207 | 4.7 | 0 |
| test_measure_fight_e [--fixed-fps 60] | 2365d66c | pass | 211 | 4.6 | 0 |
| test_measure_fight_f [--fixed-fps 60] | 2365d66c | pass | 185 | 4.6 | 0 |

test_measure_fight_d [--fixed-fps 60] @ 2365d66c, lines asked for:
```
FAIL MEASURE wild:vrykolakas new: { "win": 8 } | win of 1 11s hp46 hit6 took2 swings5; win of 1 12s hp69 hit6 took1 swings5; win of 1 9s hp22 hit6 took3 swings4; win of 1 8s hp45 hit6 took2 swings3; win of 1 8s hp71 hit6 took1 swings4; win of 1 8s hp70 hit6 took1 swings4; win of 1 8s hp48 hit6 took2 swings3; win of 1 8s hp22 hit6 took3 swings3
```

test_measure_fight_e [--fixed-fps 60] @ 2365d66c, lines asked for:
```
FAIL MEASURE wild:vrykolakas new+torch: { "win": 8 } | win of 1 11s hp46 hit6 took2 swings5; win of 1 12s hp69 hit6 took1 swings5; win of 1 9s hp22 hit6 took3 swings4; win of 1 8s hp45 hit6 took2 swings3; win of 1 8s hp71 hit6 took1 swings4; win of 1 8s hp70 hit6 took1 swings4; win of 1 8s hp48 hit6 took2 swings3; win of 1 8s hp22 hit6 took3 swings3
```

test_measure_fight_f [--fixed-fps 60] @ 2365d66c, lines asked for:
```
FAIL MEASURE wild:vrykolakas new+grave: { "win": 8 } | win of 1 7s hp73 hit4 took1 swings2; win of 1 6s hp74 hit4 took1 swings2; win of 1 6s hp99 hit3 took0 swings2; win of 1 6s hp75 hit3 took1 swings1; win of 1 6s hp100 hit3 took0 swings1; win of 1 5s hp73 hit3 took1 swings1; win of 1 6s hp75 hit3 took1 swings1; win of 1 6s hp99 hit3 took0 swings2
```

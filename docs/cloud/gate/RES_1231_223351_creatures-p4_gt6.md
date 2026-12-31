# Result 1231_223351_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-measure @ fd93a3b1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_measure_fight_f, 22:37 UTC. **What is not named here is free.**

Counted from the RESULT lines of the same run, 30 fights each (the FAIL MEASURE lines stand whole below):

| policy | won | ran | lost | mean s of the won | mean health left when won |
|---|---|---|---|---|---|
| new@v | 0 | 29 | 1 | - | - |
| new+torch@v | 6 | 23 | 1 | 24.1 | 34 |
| new+grave@v | 25 | 2 | 3 | 10.3 | 33 |

Unlike on 2365d66c, where `new+torch` was the same fight as `new` blow for blow, the torch changes it here. 946 s for the 90 fights: the clock of a runner should be 1500 s at least.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_measure_fight_f [--fixed-fps 60] | fd93a3b1 | pass | 946 | 4.9 | 0 |

test_measure_fight_f [--fixed-fps 60] @ fd93a3b1, lines asked for:
```
FAIL MEASURE wild:vrykolakas new@v: { "ran": 29, "loss": 1 } | ran of 1 11s hp24 hit5 took2 swings5; ran of 1 13s hp19 hit5 took2 swings6; loss of 1 8s hp0 hit4 took2 swings3; ran of 1 16s hp12 hit4 took2 swings8; ran of 1 9s hp21 hit5 took2 swings4; ran of 1 9s hp17 hit5 took2 swings4; ran of 1 18s hp12 hit5 took2 swings9; ran of 1 9s hp22 hit4 took2 swings4; ran of 1 8s hp22 hit5 took2 swings3; ran of 1 7s hp25 hit4 took2 swings3; ran of 1 11s hp18 hit4 took2 swings5; ran of 1 8s hp21 hit4 took2 swings3; ran of 1 14s hp15 hit5 took2 swings7; ran of 1 23s hp12 hit4 took2 swings12; ran of 1 11s hp20 hit4 took2 swings5; ran of 1 13s hp16 hit4 took2 swings6; ran of 1 7s hp24 hit4 took2 swings3; ran of 1 18s hp17 hit5 took2 swings9; ran of 1 15s hp17 hit5 took2 swings7; ran of 1 12s hp18 hit5 took2 swings6; ran of 1 11s hp24 hit5 took2 swings5; ran of 1 8s hp25 hit4 took2 swings3; ran of 1 5s hp22 hit2 took2 swings2; ran of 1 9s hp22 hit5 took2 swings4; ran of 1 11s hp23 hit5 took2 swings5; ran of 1 11s hp19 hit4 took2 swings5; ran of 1 18s hp14 hit4 took2 swings9; ran of 1 7s hp21 hit5 took2 swings3; ran of 1 14s hp16 hit4 took2 swings7; ran of 1 16s hp15 hit4 took2 swings8
FAIL MEASURE wild:vrykolakas new+torch@v: { "ran": 23, "win": 6, "loss": 1 } | ran of 1 10s hp22 hit4 took2 swings2; ran of 1 19s hp19 hit5 took2 swings4; ran of 1 10s hp24 hit3 took2 swings2; ran of 1 10s hp23 hit4 took2 swings2; ran of 1 19s hp22 hit2 took2 swings3; win of 1 26s hp22 hit7 took2 swings7; ran of 1 24s hp18 hit4 took2 swings6; win of 1 29s hp18 hit7 took2 swings8; win of 1 21s hp59 hit6 took1 swings3; ran of 1 20s hp23 hit4 took2 swings4; ran of 1 19s hp24 hit2 took2 swings3; loss of 1 23s hp0 hit5 took2 swings5; ran of 1 31s hp13 hit5 took2 swings10; win of 1 23s hp57 hit6 took1 swings5; ran of 1 13s hp25 hit2 took2 swings2; ran of 1 21s hp22 hit4 took2 swings4; ran of 1 20s hp20 hit4 took2 swings4; win of 1 24s hp23 hit7 took2 swings6; ran of 1 19s hp20 hit2 took2 swings3; ran of 1 19s hp25 hit3 took2 swings3; ran of 1 12s hp24 hit4 took2 swings3; win of 1 21s hp22 hit7 took2 swings4; ran of 1 26s hp15 hit5 took2 swings7; ran of 1 10s hp23 hit4 took2 swings2; ran of 1 10s hp24 hit4 took2 swings2; ran of 1 17s hp24 hit1 took2 swings2; ran of 1 14s hp20 hit5 took2 swings4; ran of 1 17s hp24 hit5 took2 swings3; ran of 1 12s hp24 hit4 took2 swings3; ran of 1 10s hp24 hit3 took2 swings2
FAIL MEASURE wild:vrykolakas new+grave@v: { "ran": 2, "win": 25, "loss": 3 } | ran of 1 7s hp24 hit3 took2 swings2; win of 1 8s hp23 hit6 took2 swings3; win of 1 9s hp22 hit6 took2 swings3; win of 1 11s hp20 hit6 took2 swings4; loss of 1 14s hp0 hit5 took2 swings6; win of 1 7s hp58 hit5 took1 swings2; win of 1 9s hp25 hit5 took2 swings3; win of 1 16s hp16 hit6 took2 swings7; win of 1 17s hp54 hit6 took1 swings8; win of 1 14s hp17 hit6 took2 swings6; win of 1 11s hp20 hit6 took2 swings4; win of 1 14s hp15 hit6 took2 swings6; loss of 1 8s hp0 hit5 took2 swings3; win of 1 7s hp24 hit5 took2 swings2; win of 1 8s hp58 hit5 took1 swings3; win of 1 9s hp25 hit6 took2 swings3; win of 1 13s hp20 hit6 took2 swings5; win of 1 11s hp20 hit6 took2 swings5; win of 1 9s hp21 hit6 took2 swings3; win of 1 8s hp22 hit6 took2 swings3; loss of 1 16s hp0 hit5 took2 swings7; win of 1 8s hp60 hit5 took1 swings3; win of 1 7s hp25 hit5 took2 swings2; win of 1 9s hp23 hit6 took2 swings3; win of 1 7s hp100 hit4 took0 swings2; win of 1 7s hp59 hit5 took1 swings2; win of 1 14s hp54 hit5 took1 swings6; win of 1 11s hp19 hit6 took2 swings4; ran of 1 6s hp25 hit3 took2 swings2; win of 1 10s hp22 hit6 took2 swings4
```

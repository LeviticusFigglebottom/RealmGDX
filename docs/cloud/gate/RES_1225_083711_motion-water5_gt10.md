# Result 1225_083711_motion-water5_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ 268b7460; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:38 UTC: test_leap_out, test_out_of_the_water, test_at_ease.** What is not named here is free.
Not on this commit under these names: test_test_coverage.

**test_leap_out and test_at_ease are green. test_out_of_the_water was cut at 40 minutes: no verdict of the whole, but two red rows had come by then** (OW4 and OW7 all green; OW2, OW3, OW5 and OW6 not reached; it needs 23 to 27 minutes on other branches, so here it is slower by half at least):
```
[FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 32.2 s
[FAIL] OW8 :: steered as a player does, 45 kg: 4 of 54 places keep him over 10 s, the longest 35.8 s
```
- Two shores are the slow ones with both loads: (-69.4, 5.9) toward (-74.1, 6.5), 32.2 and 35.8 s, out at about (-75.7, 0); and (-134.9, 190.1) toward (-146.1, 188.6), 19.9 and 23.0 s. With 45 kg also (-65.4, 16.4) toward (-73.6, 11.6), 12.3 s, and (-127.6, 183.1) toward (-121.9, 183.9), 10.6 s.
- In the part after that one place is told as holding him: (-131.6, 240.6) toward (-130.1, 240.6), 0 kg.
- The suite is green on 4cf6a884 and 478c3a72, which do not have this branch's swimming (who is spent goes under, every pound is felt). By itself that is no proof of the cause.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_leap_out | 268b7460 | pass | 134 | 3.1 | 0 |
| test_out_of_the_water | 268b7460 | **CUT at 2401 s** | 2401 | 4.7 | 0 |
| test_at_ease [--fixed-fps 60] | 268b7460 | pass | 213 | 3.1 | 0 |

**test_out_of_the_water** @ 268b7460 (rc=-9, 2401 s)
```
  [FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 32.2 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 4 of 54 places keep him over 10 s, the longest 35.8 s
... last lines:
     A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 45 kg: 35.8 s, at (-75.65, -1.0, 0.27)
  [FAIL] OW8 :: steered as a player does, 45 kg: 4 of 54 places keep him over 10 s, the longest 35.8 s
     A PLAYER (-131.6, 240.6) to (-130.1, 240.6), 0 kg: held, at (-130.89, -2.0, 241.81)
  [PASS] OW8 :: planted: walls all round him, and he is told as held
  [PASS] OW8 :: planted: dry on the bridge's pier in the stream is not out; dry on the bank is
     LOW LEDGE (-69.9, -134.6) to (-68.7, -134.6), 0 kg, dry after ten seconds but no further that way: at (-68.22, -1.07, -134.68), 0.53 over the water
     IN VAIN (-86.8, 24.5) to (-87.0, 24.4), 0 kg, ten seconds, then another shore: at (-89.8, -2.65, 24.2): he stood on it and slid back
     LOW LEDGE (-65.4, 16.4) to (-73.6, 11.6), 0 kg, dry after ten seconds but no further that way: at (-75.83, -1.21, 10.26), 0.39 over the water
     IN VAIN (-125.9, 165.6) to (-118.2, 166.6), 0 kg, ten seconds, then another shore: at (-118.66, -2.0, 166.41): the edge lies 0.62 over the water, within his reach and yet refused
     IN VAIN (-134.9, 190.1) to (-146.1, 188.6), 0 kg, ten seconds, then another shore: at (-145.82, -2.0, 188.58): the edge lies 0.69 over the water, within his reach and yet refused
     IN VAIN (-131.1, 200.9) to (-124.9, 200.9), 0 kg, ten seconds, then another shore: at (-125.13, -1.99, 200.9): the edge lies 0.20 over the water, within his reach and yet refused
     IN VAIN (-127.6, 210.4) to (-125.8, 210.4), 0 kg, ten seconds, then another shore: at (-126.16, -1.99, 210.58): the edge lies 0.43 over the water, within his reach and yet refused
```

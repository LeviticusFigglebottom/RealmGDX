# Result 1225_083711_motion-water5_gt6 (complete, by GT6)
- branch: claude/prod-motion-water @ 268b7460; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_swim_pose, test_swim_and_needs, test_line_climb, test_climb_out, test_figure_bones, 08:39 UTC. **What is not named here is free.**

**test_swim_pose, 3 red; no SCRIPT ERROR. The lines asked for, whole:**
```
  [FAIL] SP1 :: plate: 164 ticks under way, the steepest 38 degrees from upright, 1.56 m/s
  [FAIL] SP12 :: the head's joint over the water, lowest and highest: fresh 0.03 0.07, tired -0.09 0.03, no breath -0.04 0.02
  [PASS] SP12 :: planted, rested again he is not taken for tired (0.03)
  [PASS] SP14 :: out of wind: gone after 12.5 s; up at ["2.5", "2.9", "3.2", "3.4", "3.8", "4.0", "4.6", "5.0", "5.2", "5.5", "5.9", "6.2", "7.7", "8.4", "10.7", "11.3", "12.5"], head's joint at ["0.02", "0.00", "0.03", "0.02", "0.00", "0.02", "-0.08", "-0.02", "0.03", "0.03", "-0.01", "0.00", "0.04", "0.01", "0.03", "-0.01", "-0.46"], between them ["0.00", "-0.01", "0.01", "-0.03", "-0.01", "-0.10", "-0.09", "-0.02", "0.01", "-0.02", "-0.02", "-0.22", "-0.03", "-0.34", "-0.02", "-0.47"]; then down to -4.51
  [FAIL] SP14 :: out of wind, in plate: gone after 6.9 s; up at ["2.7", "3.0", "3.3", "3.8", "4.6", "5.6", "6.2"], head's joint at ["-0.02", "-0.01", "-0.03", "-0.04", "-0.32", "-0.01", "-0.02"], between them ["-0.03", "-0.03", "-0.07", "-0.32", "-0.32", "-0.04"]; then down to -4.63
  [PASS] SP14 :: planted, with wind left: he swims on (0.00)
  [PASS] SP15 :: out of air under water he fights his way up and is over it (0.15 at most)
  [PASS] SP16 :: a sword and shield, leather, plate: [0.0, 0.21022410381343, 0.40536004644211, 0.90470301942505] of a load
```
Which of its terms each red row misses:
- **SP1, plate:** 38 degrees where 42 are the least (`LEAST_LIE`). On 932b1774 it was 69, at the same speed of 1.56 m/s; breast stroke (59) and crawl (71) have not moved. So it is what he carries, new here, that stands him up.
- **SP12:** `gone.x < tired.x - LOWER`. Without breath his head's lowest is -0.04, tired it is -0.09: the one with no breath left lies higher than the tired one, not lower. The tired one against the fresh (-0.09, 0.03) is right.
- **SP14, in plate:** `lows[-1] < lows[0] - 0.08`. The last dip before he sinks is -0.04, the first was -0.03; it goes down to -0.32 in the fourth and fifth, then comes back up. All else holds (gone after 6.9 s, down to -4.63). In cloth the last is -0.47 and the row is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_swim_pose | 268b7460 | **FAIL** rc=3 | 197 | 3.1 | 0 |
| test_swim_and_needs [--fixed-fps 60] | 268b7460 | pass | 46 | 3.1 | 0 |
| test_line_climb | 268b7460 | pass | 90 | 3.1 | 0 |
| test_climb_out | 268b7460 | pass | 263 | 3.1 | 0 |
| test_figure_bones | 268b7460 | pass | 48 | 3.1 | 0 |

**test_swim_pose** @ 268b7460 (rc=3, 197 s)
```
  [FAIL] SP1 :: plate: 164 ticks under way, the steepest 38 degrees from upright, 1.56 m/s
  [FAIL] SP12 :: the head's joint over the water, lowest and highest: fresh 0.03 0.07, tired -0.09 0.03, no breath -0.04 0.02
  [FAIL] SP14 :: out of wind, in plate: gone after 6.9 s; up at ["2.7", "3.0", "3.3", "3.8", "4.6", "5.6", "6.2"], head's joint at ["-0.02", "-0.01", "-0.03", "-0.04", "-0.32", "-0.01", "-0.02"], between them ["-0.03", "-0.03", "-0.07", "-0.32", "-0.32", "-0.04"]; then down to -4.63
SWIM POSE: 3 FAILED
```

test_swim_pose @ 268b7460, lines asked for:
```
  [FAIL] SP1 :: plate: 164 ticks under way, the steepest 38 degrees from upright, 1.56 m/s
  [FAIL] SP12 :: the head's joint over the water, lowest and highest: fresh 0.03 0.07, tired -0.09 0.03, no breath -0.04 0.02
  [PASS] SP12 :: planted, rested again he is not taken for tired (0.03)
  [PASS] SP14 :: out of wind: gone after 12.5 s; up at ["2.5", "2.9", "3.2", "3.4", "3.8", "4.0", "4.6", "5.0", "5.2", "5.5", "5.9", "6.2", "7.7", "8.4", "10.7", "11.3", "12.5"], head's joint at ["0.02", "0.00", "0.03", "0.02", "0.00", "0.02", "-0.08", "-0.02", "0.03", "0.03", "-0.01", "0.00", "0.04", "0.01", "0.03", "-0.01", "-0.46"], between them ["0.00", "-0.01", "0.01", "-0.03", "-0.01", "-0.10", "-0.09", "-0.02", "0.01", "-0.02", "-0.02", "-0.22", "-0.03", "-0.34", "-0.02", "-0.47"]; then down to -4.51
  [FAIL] SP14 :: out of wind, in plate: gone after 6.9 s; up at ["2.7", "3.0", "3.3", "3.8", "4.6", "5.6", "6.2"], head's joint at ["-0.02", "-0.01", "-0.03", "-0.04", "-0.32", "-0.01", "-0.02"], between them ["-0.03", "-0.03", "-0.07", "-0.32", "-0.32", "-0.04"]; then down to -4.63
  [PASS] SP14 :: planted, with wind left: he swims on (0.00)
  [PASS] SP15 :: out of air under water he fights his way up and is over it (0.15 at most)
  [PASS] SP16 :: a sword and shield, leather, plate: [0.0, 0.21022410381343, 0.40536004644211, 0.90470301942505] of a load
SWIM POSE: 3 FAILED
```

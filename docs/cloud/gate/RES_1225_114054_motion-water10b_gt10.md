# Result 1225_114054_motion-water10b_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-motion-water @ 82c0bee8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 11:43 UTC: test_n_water_e2e, test_swim_pose, test_climb_out.** What is not named here is free.

**test_climb_out is not run on 82c0bee8: superseded by b380b019 (1225_122943_motion-water11b).** test_swim_pose is green.

**test_n_water_e2e on this machine is not green on 82c0bee8 (the note of motion-water11 has it green on three; this is one of them): one row of SWIM, `gasps=2` where the test wants 1.** Everything he is told is right this time ("Your lungs burn", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."), health 100 to 72.7, and every DROWN and SAVE row is green. The count is read a second after the first cough (line 362), and in that second a second one is counted here; by that, his head goes under and comes up again within it. A guess from the code, not traced. That part of the test is the same on b380b019, where this machine runs it next (motion-water11c). A `>= 1`, or no second cough within a second or two in the game, would settle it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_swim_pose | 82c0bee8 | pass | 197 | 3.2 | 0 |

test_swim_pose @ 82c0bee8, lines asked for:
```
  [PASS] SP12 :: the head's joint over the water, lowest and highest: fresh 0.03 0.07, tired -0.09 0.03
  [PASS] SP12 :: planted, rested again he is not taken for tired (0.03)
  [PASS] SP13 :: the water has him, 0 kg: two seconds later he is 0.48 m deeper, face down 82 degrees
  [PASS] SP13 :: the water has him, 45 kg: two seconds later he is 2.69 m deeper, face down 86 degrees
  [PASS] SP14 :: out of wind: gone after 12.5 s; each time from ["3.4", "5.4", "7.8", "10.6"] s, his head's joint up to ["0.03", "0.04", "0.03", "0.02"] and down to ["-0.10", "-0.20", "-0.35", "-0.46"]; then down to -4.59
  [PASS] SP14 :: out of wind, in mail: gone after 6.9 s; each time from ["0.9", "3.1", "5.9"] s, his head's joint up to ["0.00", "-0.01", "-0.03"] and down to ["-0.17", "-0.33", "-0.17"]; then down to -4.72
  [PASS] SP14 :: planted, with wind left: he swims on (0.00)
  [PASS] SP15 :: out of air under water he fights his way up and is over it (0.15 at most)
  [PASS] SP16 :: a sword and shield, leather, plate: [0.0, 0.21022410381343, 0.40536004644211, 0.90470301942505] of a load
```

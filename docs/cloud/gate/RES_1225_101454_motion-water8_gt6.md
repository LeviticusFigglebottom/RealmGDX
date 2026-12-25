# Result 1225_101454_motion-water8_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-motion-water @ c2766f79; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_n_water_e2e (once, as one of the three machines), test_climb_out, test_line_climb, test_n_water_rules, 10:15 UTC. **What is not named here is free.**

**test_climb_out, 47 of 52. Four of the five red rows (CO7 three times, CO8) are one number in the test and nothing in the game:** the common water of its ponds ends at `p.x < 379.0` (test_climb_out.gd:160). The new CO16 builds two ponds more, so all that comes after it lies 40 m further on, past that edge: there he stands in no water ("out in 0.00 s", "stands at -0.70"). The CO8 row that brings its own water is green. Cure: 419.0 there. I run it so (row "water_to_419").
**The fifth is CO16's own plant:** "taken away in the middle of it he stays where he was set down" is green (0.00 m); planted, "not knowing it, he is drawn back to the edge" moves him 0.07 m only, more than 2.0 is wanted. So the row does not show yet that it is the new rule that keeps him.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_climb_out | c2766f79 | **FAIL** rc=5 | 269 | 3.1 | 0 |
| test_line_climb | c2766f79 | pass | 84 | 3.1 | 0 |

**test_climb_out** @ c2766f79 (rc=5, 269 s)
```
  [FAIL] CO16 :: planted, not knowing it, he is drawn back to the edge: 0.07 m
  [FAIL] CO7 :: 0 kg with 100 wind: out in 0.00 s
  [FAIL] CO7 :: 45 kg with 3 wind: out in 0.00 s
  [FAIL] CO7 :: plate makes it slower: 0.00 s against 0.00 s
  [FAIL] CO8 :: wading: stands at -0.70 over the water
CLIMB OUT: 52 checks, 5 failed
```

test_climb_out @ c2766f79, lines asked for:
```
  [PASS] CO16 :: taken away in the middle of it he stays where he was set down (0.00 m)
  [FAIL] CO16 :: planted, not knowing it, he is drawn back to the edge: 0.07 m
  [FAIL] CO7 :: 0 kg with 100 wind: out in 0.00 s
  [FAIL] CO7 :: 45 kg with 3 wind: out in 0.00 s
  [FAIL] CO7 :: plate makes it slower: 0.00 s against 0.00 s
  [FAIL] CO8 :: wading: stands at -0.70 over the water
```

test_line_climb @ c2766f79, lines asked for:
```
  [PASS] LC11 :: set down elsewhere off the ladder he is there, 6.00 m from it
```

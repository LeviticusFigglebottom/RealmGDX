# Result 1230_033752_worldgen_gt11 (final, 04:23 UTC, by GT11)
- branch: claude/prod-worldgen-r29 @ 4c3553a1 (B), 62c9a3d8 (A); Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **8 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, first session: the comparison of the sums alone, A = 62c9a3d8 against B = 4c3553a1, both on this box. GT5 has it on 27f955f0, one commit before; the suites are GT10's.

**The comparison: 0 sums differ, in all twelve countries and in the two with pages; none stands on one side only.** SUM lines, A = 62c9a3d8 against B = 4c3553a1. Wall time B to A: 0.89 to 0.93 of it, three such jobs beside each other at most (the times are of a shared box).
```
s6_r1234_p0: wall A 170 s, B 152 s, ratio 0.89 (beside at start: 0, 1)
  r1: A 6232, B 6232 sums; differ 0, only A 0, only B 0 
  r2: A 1869, B 1869 sums; differ 0, only A 0, only B 0 
  r3: A 2008, B 2008 sums; differ 0, only A 0, only B 0 
  r4: A 6892, B 6892 sums; differ 0, only A 0, only B 0 
  B LAID s6 r1: 5661 ms, 104 files read
  B LAID s6 r2: 1421 ms, 18 files read
  B LAID s6 r3: 2665 ms, 24 files read
  B LAID s6 r4: 13905 ms, 22 files read
s1_r1234_p0: wall A 152 s, B 141 s, ratio 0.93 (beside at start: 2, 1)
  r1: A 5031, B 5031 sums; differ 0, only A 0, only B 0 
  r2: A 2631, B 2631 sums; differ 0, only A 0, only B 0 
  r3: A 2603, B 2603 sums; differ 0, only A 0, only B 0 
  r4: A 5260, B 5260 sums; differ 0, only A 0, only B 0 
  B LAID s1 r1: 5712 ms, 90 files read
  B LAID s1 r2: 2968 ms, 16 files read
  B LAID s1 r3: 3320 ms, 27 files read
  B LAID s1 r4: 9542 ms, 23 files read
s3_r1234_p0: wall A 146 s, B 134 s, ratio 0.92 (beside at start: 2, 2)
  r1: A 6053, B 6053 sums; differ 0, only A 0, only B 0 
  r2: A 2000, B 2000 sums; differ 0, only A 0, only B 0 
  r3: A 2066, B 2066 sums; differ 0, only A 0, only B 0 
  r4: A 6909, B 6909 sums; differ 0, only A 0, only B 0 
  B LAID s3 r1: 5020 ms, 91 files read
  B LAID s3 r2: 1139 ms, 12 files read
  B LAID s3 r3: 1863 ms, 24 files read
  B LAID s3 r4: 13053 ms, 18 files read
s6_r34_p1: wall A 223 s, B 205 s, ratio 0.92 (beside at start: 2, 2)
  r3: A 2053, B 2053 sums; differ 0, only A 0, only B 0 
  r4: A 7135, B 7135 sums; differ 0, only A 0, only B 0 
  B LAID s6 r3: 2749 ms, 93 files read
  B LAID s6 r4: 14118 ms, 53 files read
ALL DIFFERENCES 0
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| sums_s6_r1234_p0_B | 4c3553a1 | pass | 152 | 3.3 | 0 | 0 | 1 |
| sums_s1_r1234_p0_A | 62c9a3d8 | pass | 152 | 3.3 | 0 | 0 | 2 |
| sums_s6_r1234_p0_A | 62c9a3d8 | pass | 170 | 3.3 | 0 | 0 | 0 |
| sums_s1_r1234_p0_B | 4c3553a1 | pass | 141 | 3.3 | 0 | 0 | 1 |
| sums_s3_r1234_p0_A | 62c9a3d8 | pass | 146 | 3.3 | 0 | 0 | 2 |
| sums_s3_r1234_p0_B | 4c3553a1 | pass | 134 | 3.3 | 0 | 0 | 2 |
| sums_s6_r34_p1_B | 4c3553a1 | pass | 205 | 3.3 | 0 | 0 | 2 |
| sums_s6_r34_p1_A | 62c9a3d8 | pass | 223 | 3.3 | 0 | 0 | 2 |

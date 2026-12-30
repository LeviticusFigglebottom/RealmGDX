# Result 1230_033752_worldgen_gt11 (final, 04:16 UTC, by GT11)
- branch: claude/prod-worldgen-r29 @ 4c3553a1 (B), 62c9a3d8 (A); Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **8 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, first session: the comparison of the sums alone, A = 62c9a3d8 against B = 4c3553a1, both on this box. GT5 has it on 27f955f0, one commit before; the suites are GT10's.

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

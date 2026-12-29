# Result 1229_190751_worldgen_gt3 (final, 19:29 UTC, by GT3)
- branch: claude/prod-worldgen-r29 @ f0ba2d745; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Are old journeys' countries the same, bit for bit, on A = 86ae59887 and B = f0ba2d745? NO.** In every one of the six countries (seeds 1 and 6, numbers 0, 1, 2) sums differ. Each commit agrees with itself (s1 r0 laid twice on A and twice on B: 0 lines differ), so this is the code and not chance. 0 SCRIPT ERROR in all fourteen runs, every asked number was given.

| country | sums A | sums B | differ | only A | only B | pages whose ground / cover / lie differ |
|---|---|---|---|---|---|---|
| s1 r0 | 2461 | 2465 | 179 | 2 | 6 | 3 / 3 / 3 of 12 |
| s1 r1 | 5229 | 5240 | 275 | 1 | 12 | 6 / 6 / 6 of 70 |
| s1 r2 | 2670 | 2676 | 204 | 1 | 7 | 5 / 5 / 5 of 15 |
| s6 r0 | 1659 | 1665 | 81 | 0 | 6 | 2 / 4 / 4 of 11 |
| s6 r1 | 6470 | 6489 | 300 | 1 | 20 | 3 / 7 / 7 of 86 |
| s6 r2 | 1908 | 1914 | 122 | 0 | 6 | 3 / 4 / 4 of 15 |

**What differs, by key (all six together, nothing else does):** sites' `dress`, `pads` and `keep_clear`; places' `dress`; the pages above. Only on B: every place's `shape` and `own_houses` (new keys, harmless by themselves). The number of places, sites and pages is the same everywhere, and no site's place, kind or seed is among the differing keys. So nothing has moved to another spot, but what is levelled, kept clear and set out at the sites is another, and with it the ground of some pages under an old journey's feet.

DONE lines, the same on A and B but for the sums: s1 r0 3 places, 114 sites, 12 pages; s1 r1 6, 240, 70; s1 r2 3, 125, 15; s6 r0 3, 74, 11; s6 r1 10, 292, 86; s6 r2 3, 87, 15.

Proof that the diff can be red: on B, s1 r2 against s6 r2 with the prefix cut off: 1835 names in common, 1262 of them differ, 920 on one side only.

All 1,223 names: rows/1229_190751_worldgen_gt3.txt. The first 40:
```
differs  s1 r0 place hamlet_1.dress
differs  s1 r0 place hamlet_2.dress
differs  s1 r0 place hamlet_3.dress
differs  s1 r0 site 4.dress
differs  s1 r0 site 5.dress
differs  s1 r0 site 9.dress
differs  s1 r0 site 13.dress
differs  s1 r0 site 14.dress
differs  s1 r0 site 16.dress
differs  s1 r0 site 17.dress
differs  s1 r0 site 23.keep_clear
differs  s1 r0 site 23.pads
differs  s1 r0 site 23.dress
differs  s1 r0 site 24.keep_clear
differs  s1 r0 site 24.pads
differs  s1 r0 site 24.dress
differs  s1 r0 site 25.pads
differs  s1 r0 site 25.dress
differs  s1 r0 site 27.keep_clear
differs  s1 r0 site 27.pads
differs  s1 r0 site 27.dress
differs  s1 r0 site 28.keep_clear
differs  s1 r0 site 28.pads
differs  s1 r0 site 28.dress
differs  s1 r0 site 30.keep_clear
differs  s1 r0 site 30.pads
differs  s1 r0 site 30.dress
differs  s1 r0 site 32.keep_clear
differs  s1 r0 site 32.pads
differs  s1 r0 site 32.dress
differs  s1 r0 site 34.keep_clear
differs  s1 r0 site 34.pads
differs  s1 r0 site 34.dress
differs  s1 r0 site 35.keep_clear
differs  s1 r0 site 35.pads
differs  s1 r0 site 35.dress
differs  s1 r0 site 36.keep_clear
differs  s1 r0 site 36.pads
differs  s1 r0 site 36.dress
differs  s1 r0 site 37.keep_clear
```

14 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| country_sums_A2_s1_r0 | PASS | 71 | 3.2 | 1 |
| country_sums_A_s1_r0 | PASS | 68 | 3.2 | 1 |
| country_sums_A_s1_r1 | PASS | 154 | 3.2 | 1 |
| country_sums_A_s1_r2 | PASS | 81 | 3.2 | 0 |
| country_sums_A_s6_r0 | PASS | 109 | 3.2 | 2 |
| country_sums_A_s6_r1 | PASS | 186 | 3.3 | 1 |
| country_sums_A_s6_r2 | PASS | 87 | 3.2 | 1 |
| country_sums_B2_s1_r0 | PASS | 105 | 3.3 | 2 |
| country_sums_B_s1_r0 | PASS | 93 | 3.3 | 1 |
| country_sums_B_s1_r1 | PASS | 168 | 3.3 | 1 |
| country_sums_B_s1_r2 | PASS | 110 | 3.3 | 1 |
| country_sums_B_s6_r0 | PASS | 110 | 3.3 | 2 |
| country_sums_B_s6_r1 | PASS | 221 | 3.3 | 2 |
| country_sums_B_s6_r2 | PASS | 88 | 3.3 | 1 |

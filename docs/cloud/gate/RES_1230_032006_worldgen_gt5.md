# Result 1230_032006_worldgen_gt5 (final, 04:04 UTC, by GT5; 19 of 19)
- taken by GT5, 2026-12-30 03:35 UTC, whole; the comparison A against B first (SUM lines diffed below when both are in), then the suites on B
- claude/prod-worldgen-r29 @ 27f955f0; claude/prod-worldgen-r29 @ 62c9a3d8; Godot 4.8-beta5 Linux headless (no GPU)

**A = 62c9a3d8 against B = 27f955f0: the same bit for bit. 14 countries, 0 of 58,742 SUM lines differ** (seeds 1, 3, 6 with numbers 1 to 4, pages=0; seed 6 with numbers 3 and 4 once more with pages=1). SCRIPT ERROR 0 in all eight jobs.

**Time, whole job by the wall clock** (start of the engine and the sums included, one other game beside it, one run each; so the laying itself has gained more than this ratio): seed 1 A 181 s, B 172 s; seed 3 A 182 s, B 165 s; seed 6 A 203 s, B 183 s; seed 6 with pages A 268 s, B 241 s. B is 5 to 10 percent shorter.

**All eleven suites on B are green.** Below, for each seed and number, the lines on A, on B and how many differ, and B's LAID lines.

```
s1_r1234 SUM s1 r1: A 5031 B 5031 differing 0
s1_r1234 SUM s1 r2: A 2631 B 2631 differing 0
s1_r1234 SUM s1 r3: A 2603 B 2603 differing 0
s1_r1234 SUM s1 r4: A 5260 B 5260 differing 0
LAID s1 r1: 7332 ms, 90 files read
LAID s1 r2: 4048 ms, 16 files read
LAID s1 r3: 4535 ms, 27 files read
LAID s1 r4: 12690 ms, 23 files read
s3_r1234 SUM s3 r1: A 6053 B 6053 differing 0
s3_r1234 SUM s3 r2: A 2000 B 2000 differing 0
s3_r1234 SUM s3 r3: A 2066 B 2066 differing 0
s3_r1234 SUM s3 r4: A 6909 B 6909 differing 0
LAID s3 r1: 6437 ms, 91 files read
LAID s3 r2: 1529 ms, 12 files read
LAID s3 r3: 2464 ms, 24 files read
LAID s3 r4: 16801 ms, 18 files read
s6_r1234 SUM s6 r1: A 6232 B 6232 differing 0
s6_r1234 SUM s6 r2: A 1869 B 1869 differing 0
s6_r1234 SUM s6 r3: A 2008 B 2008 differing 0
s6_r1234 SUM s6 r4: A 6892 B 6892 differing 0
LAID s6 r1: 7160 ms, 104 files read
LAID s6 r2: 2010 ms, 18 files read
LAID s6 r3: 3501 ms, 24 files read
LAID s6 r4: 18303 ms, 22 files read
s6_r34_pages SUM s6 r3: A 2053 B 2053 differing 0
s6_r34_pages SUM s6 r4: A 7135 B 7135 differing 0
LAID s6 r3: 3432 ms, 93 files read
LAID s6 r4: 17729 ms, 53 files read
```

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| sums_s1_r1234_A | exit 0 | 181 | 3.3 | 0 | 0 |
| sums_s1_r1234_B | exit 0 | 172 | 3.3 | 0 | 0 |
| sums_s3_r1234_A | exit 0 | 182 | 3.3 | 0 | 0 |
| sums_s3_r1234_B | exit 0 | 165 | 3.3 | 0 | 0 |
| sums_s6_r1234_A | exit 0 | 203 | 3.3 | 0 | 0 |
| sums_s6_r1234_B | exit 0 | 183 | 3.3 | 0 | 0 |
| test_lay_work | PASS | 84 | 3.2 | 0 | 0 |
| sums_s6_r34_pages_A | exit 0 | 268 | 3.3 | 0 | 0 |
| sums_s6_r34_pages_B | exit 0 | 241 | 3.3 | 0 | 0 |
| test_quarter_edge | PASS | 52 | 3.1 | 0 | 0 |
| test_every_script_loads | PASS | 113 | 3.1 | 0 | 0 |
| test_settlement_dress | PASS | 102 | 3.2 | 0 | 0 |
| test_settlement_planner | PASS | 296 | 3.2 | 0 | 0 |
| test_quarter_edge_places | PASS | 360 | 3.3 | 0 | 0 |
| test_village_ground | PASS | 99 | 3.2 | 0 | 0 |
| test_dungeon_roster | PASS | 514 | 3.5 | 0 | 0 |
| test_place_ground | PASS | 164 | 3.2 | 0 | 0 |
| test_place_works | PASS | 124 | 3.2 | 0 | 0 |
| test_quarters | PASS | 181 | 3.3 | 0 | 0 |



### sums_s1_r1234_A: 0 lines
```

```

### sums_s1_r1234_B: 4 lines
```
LAID s1 r1: 7332 ms, 90 files read
LAID s1 r2: 4048 ms, 16 files read
LAID s1 r3: 4535 ms, 27 files read
LAID s1 r4: 12690 ms, 23 files read
```

### sums_s3_r1234_A: 0 lines
```

```

### sums_s3_r1234_B: 4 lines
```
LAID s3 r1: 6437 ms, 91 files read
LAID s3 r2: 1529 ms, 12 files read
LAID s3 r3: 2464 ms, 24 files read
LAID s3 r4: 16801 ms, 18 files read
```

### sums_s6_r1234_A: 0 lines
```

```

### sums_s6_r1234_B: 4 lines
```
LAID s6 r1: 7160 ms, 104 files read
LAID s6 r2: 2010 ms, 18 files read
LAID s6 r3: 3501 ms, 24 files read
LAID s6 r4: 18303 ms, 22 files read
```

### sums_s6_r34_pages_A: 0 lines
```

```

### sums_s6_r34_pages_B: 2 lines
```
LAID s6 r3: 3432 ms, 93 files read
LAID s6 r4: 17729 ms, 53 files read
```

# Result 1230_090204_worldgen_gt11b (whole, 09:29 UTC, by GT11's second session)
- branch: claude/prod-country-b11 @ 7d0542febb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **12 pass, 4 not**; SCRIPT ERROR lines, all runs: 0

Taken: what is named here, of what nobody else had named at 09:06 UTC; the rest is free or others'. Of point 2 the sums of seed 1, A and B; of point 3 the last three; of point 4 the last seven named here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_homes_inside | 7d0542febb | pass | 100 | 3.2 | 0 | 0 | 2 |
| country_sums~A_seed1 | a73f4df054 | pass | 217 | 3.2 | 0 | 0 | 2 |
| test_place_works | 7d0542febb | pass | 113 | 3.1 | 0 | 0 | 2 |
| country_sums~B_seed1 | 7d0542febb | pass | 218 | 3.3 | 0 | 0 | 2 |
| test_post_rail | 7d0542febb | pass | 89 | 3.9 | 0 | 0 | 2 |
| test_region_callers | 7d0542febb | RED | 116 | 4.1 | 0 | 0 | 2 |
| test_region_plan | 7d0542febb | RED | 60 | 3.1 | 0 | 1 | 2 |
| test_region_plan (run 2, beside 1) | 7d0542febb | RED | 59 | 3.1 | 0 | 1 | 1 |
| test_quarters | 7d0542febb | pass | 207 | 3.2 | 0 | 0 | 2 |
| test_region_callers~onA_a73f4df0 | a73f4df054 | pass | 97 | 3.9 | 0 | 0 | 2 |
| test_settlement_dress | 7d0542febb | pass | 101 | 3.2 | 0 | 0 | 2 |
| test_region_callers~on_ba0d5da3 | ba0d5da3aa | RED | 101 | 3.7 | 0 | 0 | 2 |
| test_country_kept | 7d0542febb | pass | 563 | 4.9 | 0 | 1 | 2 |
| test_settlement_planner | 7d0542febb | pass | 235 | 3.2 | 0 | 0 | 2 |
| test_region_switch | 7d0542febb | pass | 176 | 4.8 | 0 | 0 | 1 |
| test_region_plan~on_ba0d5da3 | ba0d5da3aa | RED | 57 | 2.9 | 0 | 1 | 2 |
| test_region_plan~onA_a73f4df0 | a73f4df054 | pass | 58 | 3.1 | 0 | 1 | 2 |

### test_region_callers, run 1: RED (exit 1)
```
FAIL at 3641 points of Belorgard's north-west quarter: 340 lie in the reach's water and answer its surface (285 wrong; 124 of them too deep to walk now), the other 3301 answer as with the region off (0 changed)
--- last lines
       material: same id 29.1%, same road / not-road class 100.0%
       field height span under 1 m x 1 m: mean 0.161, median 0.000, p95 0.500, p99 0.500, max 4.500 m
ok   design and field agree on 'on the road' at all but 0 of 93 road points
18 checks, 1 failed
```

### test_region_plan, run 1: RED (exit 1)
```
[FAIL] [RGN-D3] golden digest of country number 2, seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got 2649d49ef27a4b6c42baf3b079fdfc8b279593446943f622186bc4270dccd4b4
[FAIL] [RGN-D3] golden digest of country number 2, seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got f9f84a33b266b9c79af5bb4493d24d16617c742477104567c2c0fd86aaa61166
[FAIL] [RGN-D3] golden digest of country number 2, seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got 68029ec755ace6d89512c2d1f6c602ebe22340cfc86f71b8250f9d13b7b890d3
[FAIL] [RGN-D3] golden digest of country number 3, seed1_default (Linux-measured) -- expected 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf got 701496ec5aba3991811da1ea5060f41d1484f9cbd33a92df6d9be4b98752b1fe
[FAIL] [RGN-D3] golden digest of country number 3, seed7_default (Linux-measured) -- expected 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9 got c6b595b70833d40017fd0ec278efb2490cb1a1fafdb97bff49aa7e54ff104848
[FAIL] [RGN-D3] golden digest of country number 3, seed424242_tiny_cold (Linux-measured) -- expected 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a got 689b0f31ce15e8a69636f88b560b559071b72177229f78c495e2216285ab7cd0
--- last lines
  [PASS] [RGN-I1] on 34 plans: a road at a basin gate is a highroad, the highroads from each gate run on to their own edge node on the bounds, node ids match their kinds, synthetic hamlets have settlement_id 0; hamlet ids are hub then hamlet_1.. without a gap, 3 or 4 outlying, none unplaced (start.p
  [PASS] [RGN-H1] planner sources: no raw RNG, clock, OS, files, scene tree, C-library maths or registry nouns
  [PASS] [RGN-H2] zero orphan nodes -- 0.0
REGION_PLAN: 73 passed, 6 failed, 27315 ms
```

### test_region_plan, run 2: RED (exit 1)
```
[FAIL] [RGN-D3] golden digest of country number 2, seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got 2649d49ef27a4b6c42baf3b079fdfc8b279593446943f622186bc4270dccd4b4
[FAIL] [RGN-D3] golden digest of country number 2, seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got f9f84a33b266b9c79af5bb4493d24d16617c742477104567c2c0fd86aaa61166
[FAIL] [RGN-D3] golden digest of country number 2, seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got 68029ec755ace6d89512c2d1f6c602ebe22340cfc86f71b8250f9d13b7b890d3
[FAIL] [RGN-D3] golden digest of country number 3, seed1_default (Linux-measured) -- expected 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf got 701496ec5aba3991811da1ea5060f41d1484f9cbd33a92df6d9be4b98752b1fe
[FAIL] [RGN-D3] golden digest of country number 3, seed7_default (Linux-measured) -- expected 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9 got c6b595b70833d40017fd0ec278efb2490cb1a1fafdb97bff49aa7e54ff104848
[FAIL] [RGN-D3] golden digest of country number 3, seed424242_tiny_cold (Linux-measured) -- expected 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a got 689b0f31ce15e8a69636f88b560b559071b72177229f78c495e2216285ab7cd0
--- last lines
  [PASS] [RGN-I1] on 34 plans: a road at a basin gate is a highroad, the highroads from each gate run on to their own edge node on the bounds, node ids match their kinds, synthetic hamlets have settlement_id 0; hamlet ids are hub then hamlet_1.. without a gap, 3 or 4 outlying, none unplaced (start.p
  [PASS] [RGN-H1] planner sources: no raw RNG, clock, OS, files, scene tree, C-library maths or registry nouns
  [PASS] [RGN-H2] zero orphan nodes -- 0.0
REGION_PLAN: 73 passed, 6 failed, 27369 ms
```

### test_region_callers~on_ba0d5da3, run 1: RED (exit 1)
```
FAIL at 3641 points of Belorgard's north-west quarter: 340 lie in the reach's water and answer its surface (285 wrong; 124 of them too deep to walk now), the other 3301 answer as with the region off (0 changed)
--- last lines
       material: same id 28.1%, same road / not-road class 99.9%
       field height span under 1 m x 1 m: mean 0.161, median 0.000, p95 0.500, p99 0.500, max 4.500 m
ok   design and field agree on 'on the road' at all but 0 of 65 road points
18 checks, 1 failed
```

### test_region_plan~on_ba0d5da3, run 1: RED (exit 1)
```
[FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a got ed7951f07751dc90616ad221f27245da1fa265e807b2215f20fe9780448249e0
[FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1 got 427a1cb196c3b0b94a1553b15d4fcbe8507334d999c6635a8e8faa98a7a1c0b0
[FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945 got 3207fb2948404b22b401f94b94cf93ee43ca4d4749d07fbc3946bca8a99c3428
--- last lines
  [PASS] [RGN-I1] on 34 plans: a road at a basin gate is a highroad, the highroads from each gate run on to their own edge node on the bounds, node ids match their kinds, synthetic hamlets have settlement_id 0; hamlet ids are hub then hamlet_1.. without a gap, 3 or 4 outlying, none unplaced (start.p
  [PASS] [RGN-H1] planner sources: no raw RNG, clock, OS, files, scene tree, C-library maths or registry nouns
  [PASS] [RGN-H2] zero orphan nodes -- 0.0
REGION_PLAN: 73 passed, 3 failed, 29282 ms
```

### country_sums~A_seed1, run 1: the lines asked for (3)
```
LAID s1 r0: 2856 ms, 55 files read
LAID s1 r1: 6622 ms, 45 files read
LAID s1 r2: 3519 ms, 10 files read
```

### country_sums~B_seed1, run 1: the lines asked for (3)
```
LAID s1 r0: 2672 ms, 57 files read
LAID s1 r1: 6127 ms, 48 files read
LAID s1 r2: 3092 ms, 10 files read
```

**Point 2, seed 1, pages=1 (A = a73f4df0 with this commit's country_sums.gd copied in, as its header says; B = 7d0542fe with ground=3): the old countries are the same, bit for bit.**

| number | sums on A | sums on B | differing | only on B |
|---|---|---|---|---|
| 0 | 2461 | 2467 | 0 | 6 |
| 1 | 5229 | 5241 | 0 | 12 |
| 2 | 2670 | 2676 | 0 | 6 |

Every one of the 24 lines that only B has is a place's new `shape` or `own_houses`. Seed 6 is GT14's.

**The two reds.**
- test_region_callers: green on A, **red on SLOPES' ba0d5da3 with the very same line** (285 of 340 points): it comes from SLOPES. Their test on claude/prod-living-waters, 82be385c ("knows the water under the shore's skin"), is not in this join; on that branch the suite is down to 4 points of 56.
- test_region_plan, six rows RGN-D3: green on A, red on ba0d5da3 as well. GT13 has the cause (RES_1230_085504_worldgen_gt13.md): the test lays the river bed by the newest ground number, its digests were measured on ground 3. No old country has moved: see the sums above.

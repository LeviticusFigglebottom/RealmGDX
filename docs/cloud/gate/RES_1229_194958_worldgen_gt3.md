# Result 1229_194958_worldgen_gt3 (final, 20:08 UTC, by GT3)
- branch: claude/prod-worldgen-r29 @ 9da8f3e34; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**One script of 9da8f3e34 does not compile, and it is only a test: game/world/settlement/tests/test_village_ground.gd:8, "Assigned value for constant "F" isn't a constant expression".** It is the only one of all scripts (the whole check has run). You asked to stop in that case; I stopped test_village_ground (it cannot run) and let the rest go on, because no game script and none of the other suites loads that file. If you would rather have the list on the mended commit, say so.

**Are old journeys' countries the same bit for bit on B = 9da8f3e34 and A = 86ae59887? STILL NOT.** Closer than f0ba2d745, but in every one of the six countries more differs than the expected `shape` and `own_houses` (A's sums are those of 1229_190751):

```
s1 r0: A 2461, B 2465 sums; differ 179, only A 2, only B 0 beside 6 shape/own_houses {'site #.dress': 68, 'site #.pads': 55, 'site #.keep_clear': 43, 'page (#, #).ground': 4, 'page (#, #).cover': 4, 'page (#, #).lie': 4, 'place hamlet_#.dress': 3}
s1 r1: A 5229, B 5241 sums; differ 235, only A 0, only B 0 beside 12 shape/own_houses {'site #.dress': 103, 'site #.keep_clear': 59, 'site #.pads': 51, 'place hamlet_#.dress': 6, 'page (#, #).cover': 6, 'page (#, #).lie': 6, 'page (#, #).ground': 4}
s1 r2: A 2670, B 2676 sums; differ 90, only A 0, only B 0 beside 6 shape/own_houses {'site #.dress': 48, 'site #.keep_clear': 29, 'site #.pads': 6, 'place hamlet_#.dress': 2, 'page (#, #).cover': 2, 'page (#, #).lie': 2, 'page (#, #).ground': 1}
s6 r0: A 1659, B 1665 sums; differ 57, only A 0, only B 0 beside 6 shape/own_houses {'site #.dress': 30, 'site #.keep_clear': 18, 'place hamlet_#.dress': 3, 'site #.pads': 2, 'page (#, #).cover': 2, 'page (#, #).lie': 2}
s6 r1: A 6470, B 6490 sums; differ 289, only A 1, only B 1 beside 20 shape/own_houses {'site #.dress': 121, 'site #.keep_clear': 73, 'site #.pads': 61, 'page (#, #).cover': 11, 'page (#, #).lie': 11, 'place hamlet_#.dress': 10, 'page (#, #).ground': 4}
s6 r2: A 1908, B 1914 sums; differ 31, only A 0, only B 0 beside 6 shape/own_houses {'site #.dress': 15, 'site #.keep_clear': 7, 'place hamlet_#.dress': 3, 'site #.pads': 2, 'page (#, #).cover': 2, 'page (#, #).lie': 2}
```
All names: rows/1229_194958_worldgen_gt3.txt. The first 40:
```
differs  s1 r0 place hamlet_1.dress
differs  s1 r0 place hamlet_2.dress
differs  s1 r0 place hamlet_3.dress
differs  s1 r0 site 4.keep_clear
differs  s1 r0 site 4.pads
differs  s1 r0 site 4.dress
differs  s1 r0 site 5.keep_clear
differs  s1 r0 site 5.pads
differs  s1 r0 site 5.dress
differs  s1 r0 site 6.keep_clear
differs  s1 r0 site 6.pads
differs  s1 r0 site 6.dress
differs  s1 r0 site 8.keep_clear
differs  s1 r0 site 8.pads
differs  s1 r0 site 8.dress
differs  s1 r0 site 9.keep_clear
differs  s1 r0 site 9.pads
differs  s1 r0 site 9.dress
differs  s1 r0 site 10.pads
differs  s1 r0 site 10.dress
differs  s1 r0 site 11.keep_clear
differs  s1 r0 site 11.dress
differs  s1 r0 site 12.pads
differs  s1 r0 site 12.dress
differs  s1 r0 site 13.keep_clear
differs  s1 r0 site 13.pads
differs  s1 r0 site 13.dress
differs  s1 r0 site 14.keep_clear
differs  s1 r0 site 14.pads
differs  s1 r0 site 14.dress
differs  s1 r0 site 16.keep_clear
differs  s1 r0 site 16.pads
differs  s1 r0 site 16.dress
differs  s1 r0 site 17.keep_clear
differs  s1 r0 site 17.pads
differs  s1 r0 site 17.dress
differs  s1 r0 site 18.pads
differs  s1 r0 site 19.pads
differs  s1 r0 site 20.pads
differs  s1 r0 site 20.dress
```

**test_region_plan: green, and its planted fault bites as you asked:** with `>= RegionSwitch.MOUTHS` in `build` (scratch tree) exactly the three golden rows of country number 2 are red (they then give number 3's digests), the three of number 3 stay green, nothing else moves.

**What differs, in words** (seed 6, number 2, sites 13, 14, 15, 17, 20 and hamlet_1 dumped on both commits):
- `yards` and `chains` of the dressing: the yard fences take other cells and carry fewer posts' heights (site 13, chain 1: `ys` 30 to 13; site 17, chain 0: 35 to 21). So "old journeys keep the fences they were laid out with" does not hold yet for these.
- `props`: other places, turns and kinds. Site 13 prop 4 from (237.75, 564.75) to (227.75, 563.25); site 15 prop 4 was a `plank_stack` and is `barrels` 0.45 m on.
- `pads`: 8 numbers more in sites 13 (1840 to 1848) and 17 (440 to 448), as in the dressing's own pads; `keep_clear` follows the props.
- `trees` of the dressing: site 14 had 7, has 5 (an oak and a thicket gone); site 20 had 1, has 2.
Read from this, not proved: the props and trees come after the yards, so the yards' fences are the place to look first; site 14 and 20 differ in their trees alone, which may be a second cause.

**test_settlement_dress:** all rows of the settlements green; red "planted: a ring with one cell out is named". On 86ae59887 that row is green, so the check of the rings no longer sees the fault on this branch (perhaps a ring may now be open where a fence ends).

**test_quarter_edge:** green. **test_quarter_edge_places:** red QP1 (19 faults) and QP3 (7); the suite does not exist on 86ae59887, so there is no older verdict beside it. Not repeated: it is reckoned from seeds. All its faults:
```
     seed 3 settlement_hamlet_1: q0: street 3 crosses its edge at (6.3, 624.2) and is no way in
     seed 3 settlement_hamlet_1: q0: street 3 crosses its edge at (1.4, 636.5) and is no way in
     seed 3 q0: nobody comes from its middle to the way in at (12.3, 625.9)
     seed 3 q0: nobody comes from its middle to the way in at (-6.7, 652.9)
     seed 3 q0: nobody comes from its middle to the way in at (-30.9, 614.1)
     seed 3 q0: nobody comes from its middle to the way in at (-7.0, 638.1)
     seed 3 q0: nobody comes from its middle to the way in at (-1.5, 642.8)
     seed 3 q0: nobody comes from its middle to the way in at (1.9, 642.7)
     seed 5 q0: nobody comes from its middle to the way in at (467.1, -444.5)
     seed 5 q0: nobody comes from its middle to the way in at (484.7, -442.9)
     seed 5 q0: nobody comes from its middle to the way in at (497.3, -444.3)
     seed 5 q0: nobody comes from its middle to the way in at (462.0, -457.3)
     seed 5 q0: nobody comes from its middle to the way in at (462.0, -452.1)
     seed 5 q0: nobody comes from its middle to the way in at (637.3, 136.2)
     seed 6 q0: nobody comes from its middle to the way in at (-71.5, 615.7)
     seed 8 q0: nobody comes from its middle to the way in at (816.8, -456.8)
     seed 8 q0: nobody comes from its middle to the way in at (832.0, -483.6)
     seed 9 q0: open at (-141.1, 586.5)
     seed 10 q0: open at (5.1, 745.3)
     seed 3 settlement_hamlet_3: the plot of settlement_hamlet_3_b0 is bare (0 pieces)
     seed 4 settlement_hamlet_2: the plot of settlement_hamlet_2_b4 is bare (0 pieces)
     seed 5 settlement_hamlet_3: the plot of settlement_hamlet_3_b0 is bare (0 pieces)
     seed 7 settlement_hamlet_3: the plot of settlement_hamlet_3_b0 is bare (0 pieces)
     seed 8 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces)
     seed 9 settlement_hamlet_3: the inn settlement_hamlet_3_b0 has no hitching rail
     seed 9 settlement_hamlet_3: the plot of settlement_hamlet_3_b3 is bare (0 pieces)
```

9 pass, 4 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| country_sums_B_s1_r0 | PASS | 116 | 3.3 | 2 |
| country_sums_B_s1_r1 | PASS | 186 | 3.3 | 2 |
| country_sums_B_s1_r2 | PASS | 107 | 3.3 | 2 |
| country_sums_B_s6_r0 | PASS | 112 | 3.3 | 1 |
| country_sums_B_s6_r1 | PASS | 213 | 3.3 | 2 |
| country_sums_B_s6_r2 | PASS | 122 | 3.3 | 2 |
| test_every_script_loads | **red** | 147 | 3.1 | 1 |
| test_quarter_edge | PASS | 54 | 3.1 | 2 |
| test_quarter_edge_places | **red** | 392 | 3.3 | 2 |
| test_region_plan | PASS | 78 | 3.1 | 2 |
| test_region_plan.PLANTED_mouths | **red** | 73 | 3.1 | 2 |
| test_settlement_dress | **red** | 125 | 3.2 | 2 |
| test_settlement_dress.on_86ae5988 | PASS | 75 | 3.1 | 2 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Assigned value for constant "F" isn't a constant expression.
FAIL ES0 3607 scripts load  [res://world/settlement/tests/test_village_ground.gd]
```

test_quarter_edge_places:
```
FAIL QP1 30 quarters, 17 with a line, 2497 m of it, 53 ways in, 12 open on a side; 19 faults: seed 3 settlement_hamlet_1: q0: street 3 crosses its edge at (6.3, 624.2) and is no way in; seed 3 settlement_hamlet_1: q0: street 3 crosses its edge at (1.4, 636.5) and is no way in; seed 3 q0: nobody comes from its middle to the way in at (12.3, 625.9); seed 3 q0: nobody comes from its middle to the way
FAIL QP3 7 breaches of the dressing's rule: seed 3 settlement_hamlet_3: the plot of settlement_hamlet_3_b0 is bare (0 pieces); seed 4 settlement_hamlet_2: the plot of settlement_hamlet_2_b4 is bare (0 pieces); seed 5 settlement_hamlet_3: the plot of settlement_hamlet_3_b0 is bare (0 pieces); seed 7 settlement_hamlet_3: the plot of settlement_hamlet_3_b0 is bare (0 pieces); seed 8 settlement_hamlet
```

test_region_plan.PLANTED_mouths:
```
  [FAIL] [RGN-D3] golden digest of country number 2, seed1_default (Linux-measured) -- expected 921b47e2abc3111f00558c515090503b68b3cec232bcd6ccc97273ddd1d472a0 got 966df167936ee57e104df4694004c549ba1a49846eb8a6ec9af7fded42fd0daf
  [FAIL] [RGN-D3] golden digest of country number 2, seed7_default (Linux-measured) -- expected d87bde7a83472970f8756cd7a0a48cbf00c3c45578191d4f84968c2562f2ee17 got 00fc6d32fb26d9bcc6cd6dfc03934c0c7a771308fa7b67805d9f38e72d19a4b9
  [FAIL] [RGN-D3] golden digest of country number 2, seed424242_tiny_cold (Linux-measured) -- expected b9f6cf7dc7be973a83898ba1ef796fcdee45d1a85528152bfab29d6e6e4561a2 got 5646cf2bffa9975dbb30c3d988872611409d36eca7b0b6409238d665e8d2111a
```

test_settlement_dress:
```
FAIL planted: a ring with one cell out is named
SETTLEMENT DRESS: 1 FAILED
```

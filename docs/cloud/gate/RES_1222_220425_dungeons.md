**Newer: 924cbb6b, RES_1222_222654_dungeons.md: test_barrow_mouth is green there.**

# Result 1222_220425_dungeons, the playtest blocker (part 1, 22:12 UTC, by GT3)
- branch: claude/prod-dungeon-ends @ 073d6f85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside. The runs go on; these lines are printed already.

**test_barrow_mouth and test_barrow_end are RED without a plant:**
```
test_barrow_mouth  [PASS] BM1 its words from before the arch to the foot of the stair and nowhere else []
                   [FAIL] BM2 from the road to the foot of the stair (0.31 m short, 1.68 m below the sill) and out again (0.33 m short)
                   [FAIL] BM3 down true; up 0.10 m from the sill, looking out 1.00, the horse moved 0.00 m; beside her the key is '', in the arch ''
test_barrow_end    [FAIL] BE1 he lies on it, head to the left, hands on his breast (off: ["head at (-0.45, 0.85, 0.0)"]); a player stands 1.30 m from the chest, 2.60 m from the stone, 6.00 m before it
                   [PASS] BE2 BE3 BE4
```
Which term of each check fails, read from the tests:
- BM2: `foot_y < top - 1.7`: he stands 1.68 m below the sill, 2 cm too little. The walk in and out is good (0.31 and 0.33 of at most 0.5 m).
- BM3: `by_her == "mount"`: beside the horse (`on(5.2, -0.4)`, she at `on(4.6, 1.2)`) `interact_target` gives '' and not 'mount'. All the other terms hold: he goes down, comes up 0.10 m from the sill, looks out, the horse has not moved.
- BE1: the head must lie at least 0.5 m to the left of the bier's middle and lies at 0.45. Everything else of the pose is inside.
- Plants so far: `wall` BM2 red with 3.68 m short, `village` BM3 red with 120.64 m from the sill: both are caught, but both checks are red without a plant too, so they prove nothing yet.

## Part 2 (22:16 UTC): the two suites to their ends
test_barrow_mouth: 2 passed, 3 failed (206 s; the same in all three runs, planted or not). test_barrow_end: 6 passed, 3 failed (216 s). SCRIPT ERROR 0.
```
test_barrow_mouth  [FAIL] BM4 saved below true, loaded below true, up 0.10 m from the sill, the horse 92.94 m from where he left her
                   [PASS] BM5
test_barrow_end    [PASS] BE8 BE5
                   [FAIL] BE7 a chest of 6: one out, his own in, 5; after a load 5, nothing on the floor (0 heaps)
                   [FAIL] BE6 0 ways into the water, 0 without a way out []
```
- **Correction, 22:38 UTC: BM4 is not what a player meets by riding there.** On 924cbb6b the test saddles and rides her first, and she stands where he left her, 0.00 m, after two saves and loads (RES_1222_222654_dungeons.md). On this commit she had only been granted and placed, never ridden. First reading, too strong: he saves below, loads, comes up, and the horse is 92.94 m from where he left her (limit 0.5 m), the same number three times of three.
- BE7: one thing is taken out, but nothing goes back in: the chest holds 5 where the check wants 6 (`left.items.size() == inside`). The test looks for a `healing_draught` among his things to put in; either he has none here or `put` refuses it. After the load the 5 are kept.
- BE6: `tried > 0` fails: this barrow has no way into water at the four corners of a pool, so nothing was tested (no pool, or all corners dry).

## Part 3 (22:15 UTC): the plants of test_barrow_end; every one is seen, but two of them only by a number, since the check is red anyway
| plant | what it turns | without the plant |
|---|---|---|
| aloft | **BE8 red**: he stands 40.00 m from floor that leads to the stair | BE8 green |
| forget | **BE4 and BE5 red**: 2 blades, 2 Fordkeeper | both green |
| afloat | BE1: the whole figure at 1.31 m, not only the head | BE1 red already, the head alone |
| leak | BE7: 4 things after the load, not 5 | BE7 red already |

BE1, BE6 and BE7 are red in all five runs with the same numbers, BM2, BM3 and BM4 in all three: no chance and no load.

**Final, 23:52 UTC:** vault_hero, items_valley_live and esc_takes_the_top ran on the newer d934385a (RES_1222_231347_dungeons.md), all three green; the puzzles on 924cbb6b (RES_1222_222654_dungeons.md).

## The other suites (23:49 UTC, 23 of 28 runs)
| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_key_as_told | PASS | 151 | 2.5 |
| test_orientation_live | PASS | 330 | 4.1 |
| test_overhaul_p4_valley_world | PASS | 187 | 4.8 |
| test_live_play_fixes_b | **red** (rc=1) | 187 | 4.6 |
| test_home_land | **red** (rc=1) | 647 | 3.0 |
| test_region_readers | PASS | 170 | 2.2 |
| test_region_safety | killed for memory by this box, runs again | 561 | 3.4 |
| test_settlement_reasons | PASS | 298 | 2.6 |
| test_region_entrances | PASS | 635 | 3.6 |
| test_living_valley_integrated | PASS | 514 | 3.2 |
| test_ui_safe_zone | PASS | 46 | 1.9 |
| test_valley_mounts | **red** (rc=1) | 215 | 3.0 |
| test_way_back+ledge | **red** (rc=1) | 58 | 1.7 |
| test_ws8b_valley_barrow | PASS | 169 | 2.7 |
| test_valley_site_dungeon_mount | **red** (rc=1) | 298 | 3.0 |
| test_barrow_halls | PASS | 373 | 1.8 |
| test_vault_journey | PASS | 354 | 4.4 |
| test_barrow_keeps_him | PASS | 505 | 2.4 |
| test_way_back | **red** (rc=1) | 975 | 2.0 |
| test_item_loop | PASS | 34 | 1.6 |
| test_ws5c_one_purse | PASS | 131 | 2.4 |
| test_flagon_door | PASS | 155 | 4.3 |
| test_region_safety~2 | PASS | 376 | 3.5 |

test_live_play_fixes_b:
```
  [FAIL][ONBOARD] OnboardingCard stays compact across all 5 beats (max_h=280.0px, max_min_h=280.0px <= 220px), hud_iron wash card (no flat bordered panel), 0 'SLOT' text
  [FAIL][ONBOARD] OnboardingCard stays compact across all 5 beats (max_h=280.0px, max_min_h=280.0px <= 220px), hud_iron wash card (no flat bordered panel), 0 'SLOT' text
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=106, mesh_surfaces=165, multimeshes=17, structures=35, floating=0)
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=106, mesh_surfaces=165, multimeshes=17, structures=35, floating=0)
```

test_home_land:
```
FAIL the old save: its own ground
FAIL saved again and loaded: its own ground
FAIL and stands on the old ground
SUMMARY 3 FAILED
```

test_valley_mounts:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 101.5 us, idle 5.3 us, live average 235.2 us
```

test_way_back+ledge:
```
  [FAIL] WB1 the barrow: 2 built, 351243 cells, a way back from each -- NOT: seed 4001 level 0: 185379 cells without a way back, one at (573, 40, 576); walk clean true
```

test_valley_site_dungeon_mount:
```
  [FAIL] SM14 the level behind the stair was built ahead of him; going down took 1932 ms on the main thread
SUMMARY: 20/21 PASS, 1 FAIL
```

test_way_back:
```
  [FAIL] WB1 the barrow: 8 built, 1381657 cells, a way back from each -- NOT: seed 4001 level 0: 185379 cells without a way back, one at (573, 40, 576); walk clean true
  [FAIL] WB2 barrow: 7 built, 1901541 cells, a way back from each -- NOT: seed 8919 level 0: 116476 cells without a way back, one at (283, 24, 51); walk clean true
  [FAIL] WB2 catacomb: 7 built, 1787817 cells, a way back from each -- NOT: seed 8919 level 0: 152841 cells without a way back, one at (301, 24, 50); walk clean true
  [FAIL] WB2 cave: 7 built, 1576644 cells, a way back from each -- NOT: seed 8919 level 0: 73231 cells without a way back, one at (641, 36, 33); walk clean true
  [FAIL] WB2 delve_hold: 7 built, 1644331 cells, a way back from each -- NOT: seed 8919 level 0: 155451 cells without a way back, one at (302, 24, 54); walk clean true
  [FAIL] WB2 flooded_depth: 7 built, 1560614 cells, a way back from each -- NOT: seed 8919 level 0: 121879 cells without a way back, one at (364, 26, 141); walk clean true
  [FAIL] WB2 lair: 7 built, 1041709 cells, a way back from each -- NOT: seed 8919 level 0: 79054 cells without a way back, one at (167, 42, 68); walk clean true
  [FAIL] WB2 lava_depth: 7 built, 1484487 cells, a way back from each -- NOT: seed 8919 level 0: 140842 cells without a way back, one at (836, 26, 143); walk clean true
  [FAIL] WB2 mine: 7 built, 1341277 cells, a way back from each -- NOT: seed 8919 level 0: 165705 cells without a way back, one at (532, 24, 52); walk clean true
  [FAIL] WB2 ruin_hideout: 7 built, 2310873 cells, a way back from each -- NOT: seed 8919 level 0: 160676 cells without a way back, one at (512, 24, 50); walk clean true
  [FAIL] WB2 sewer: 7 built, 1402087 cells, a way back from each -- NOT: seed 8919 level 0: 114493 cells without a way back, one at (105, 24, 50); walk clean true
  [FAIL] WB2 spire: 21 built, 2172845 cells, a way back from each -- NOT: seed 8919 level 0: 103971 cells without a way back, one at (595, 24, 58); walk clean true
  [FAIL] WB2 sunken_temple: 7 built, 1553496 cells, a way back from each -- NOT: seed 8919 level 0: 163444 cells without a way back, one at (311, 24, 71); walk clean true
  [FAIL] WB2 warren: 7 built, 1483164 cells, a way back from each -- NOT: seed 8919 level 0: 91602 cells without a way back, one at (616, 24, 62); walk clean true
```

SCRIPT ERROR 0

## What the reds are
- test_way_back (924cbb6b): the test's own fault, not the dungeons': it appended to a copy (`cols[c] as PackedInt32Array`), so it found no way back anywhere. Repaired in 272955ec; the answer from there is in RES_1222_225652_dungeons.md.
- test_home_land: the stair in an old journey's ground, see RES_1222_222654_dungeons.md; the check is a new one in 272955ec.
- test_live_play_fixes_b: red on the base 950e90a4 too, the same two (ONBOARD, ARCH).
- test_valley_mounts PERF 101.5 us (limit 100) and test_valley_site_dungeon_mount SM14 1932 ms: times, with 3 jobs beside. SM14 is to be repeated alone, on b0ed0215 too.

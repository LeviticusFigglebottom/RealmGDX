# Result 0101_081253_slopes-rim28-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-slopes-falls2 @ a1c80051; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_falls_rim, test_falls_footing, test_old_ground, test_plants_in_place, test_noise_seams, 08:19 UTC. **What is not named here is free.**

**test_falls_rim on a1c80051: one row red, FR10, and only its planted half.** In play no cell of the pool's bank stands as a step with sides of raw earth (0, as wanted). But with the fault planted ("the bank as the pads cut it") it counts 0 too, where more than 20 are asked: **so FR10 cannot see the fault and its green half proves nothing yet.** Either the plant does not take hold any more, or the count looks for another shape since the stones bend as well. All other rows green, FR11 (the sheet drawn from the back to the front) and FR9 among them.

**What had not begun runs on 55fffe28, the lane's newest commit (0101_085205_slopes-rim30-p4), where test_falls_rim is green, FR10 with its planted half too (0 in play, 284 planted).**

**test_old_ground on 55fffe28: OG3 red, and nothing an old journey stands on has moved:** all six sums of grounds 1 to 3 (OG1, both seeds) are as they were, and the planted cell is told. OG3 compares the newest ground with itself after `rock_foot` and `green_shelf` are switched off: 2452 covers differ by the falls (as wanted), 0 elsewhere (as wanted), but **heights differ too, where none may.**
**Read, not tried:** it comes from `soft_pads`. VoxelTerrainField line 1353 bends a pad's bank where `soft_pads and shelf_grows(x, z)`, and `shelf_grows` (line 1143) begins with `green_shelf`. So `green_shelf = false` takes the bending away with the grass, and the heights with it. Either line 1353 asks `_pool_shore` and the ground's number without `green_shelf`, or the test lets heights differ there.

**test_plants_in_place on 55fffe28: PI5 red, two stones.** In Belorgard two `rim_stones` lie in the water of the falls' pool, the worst 14 cm deep at (-79.1, -1.7, -159.5); 7.5 cm are allowed for what has no leave to wade (`carpet.wade`). Of 603987 small plants four are in water in all, 254 lie on it. Every other row green: nothing in a body, no tree in water, no plant off its ground, the planted rows told. A stone at a pool's rim may well lie in it; then `rim_stones` wants the leave, or they lie a hand higher.
Read, not tried: ground_carpet.gd:950 sets these stones 12 cm into the turf (`y - 0.12 * size` beside rock) after it has looked at the water, so one that stands at the water's edge ends up just so deep in it.

**test_noise_seams: green in what it reads (NS1); NS2, the picture, was not drawn here (no window), so it says nothing of how it looks.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_falls_rim | a1c80051 | **FAIL** rc=1 | 205 | 4.7 | 0 |
| test_falls_footing [--fixed-fps 60] | 55fffe28 | pass | 656 | 5.4 | 0 |
| test_old_ground | 55fffe28 | **FAIL** rc=1 | 241 | 3.6 | 0 |
| test_plants_in_place | 55fffe28 | **FAIL** rc=1 | 289 | 4.6 | 0 |
| test_noise_seams | 55fffe28 | pass | 2 | 0.0 | 0 |

**test_falls_rim** @ a1c80051 (rc=1, 205 s)
```
FAIL FR10 0 cells of the pool's bank stand as steps with sides of raw earth []; planted, as it was: 0 []
test_falls_rim: 1 FAILED
```

**test_old_ground** @ 55fffe28 (rc=1, 241 s)
```
FAIL OG3 the newest ground: no height changed, 2452 covers by the falls, 0 elsewhere
test_old_ground: 1 FAILED
```

**test_plants_in_place** @ 55fffe28 (rc=1, 289 s)
```
FAIL PI5 in Belorgard none grows inside anything solid or under water
PLANTS IN PLACE done, FAILS 1
```

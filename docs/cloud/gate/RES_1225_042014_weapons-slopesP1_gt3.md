# Result 1225_042014_weapons-slopesP1_gt3 (part, 1 to come, 04:30 UTC, by GT3)
- branch: claude/prod-living-waters @ 857a8862b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_old_jetty.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**857a8862b does not compile: world/grammar/voxel_craft.gd line 992** calls `set_voxel(Vector3i(...), 0)`; it wants x, y, z and the value. Everything that depends on VoxelCraft fails with it (the valley's session, the matter sites, water, weather).

**The rows below are 857a8862b with that one line mended in my copy,** nothing else: `p.vol.set_voxel(1 + (variant % 2) * 2, p.gy + tall, 1, 0)`.

**test_post_rail: 6 of 7, and the fences are without a fault.** Row Y is red for its sample alone: it wants more than 20 yards and paddocks, and this seed's settlements have 11 with a fence. In those 11 (110 posts, 180 m) every count of faults is 0, the ends too. Take a second seed, or 10 for the 20. The planted stair (F) is told: 500 of 752 pieces were posts.

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_yard_animals

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 134 | 2.7 | 0 |
| test_post_rail | **red** | 43 | 3.3 | 1 |
| test_river_fall | PASS | 77 | 3.4 | 1 |
| test_settlement_dress | PASS | 75 | 2.5 | 2 |
| test_yard_animals | PASS | 71 | 3.9 | 1 |

test_post_rail:
```
FAIL Y 11 yards and paddocks: 110 posts, 99 bays, 180 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
```

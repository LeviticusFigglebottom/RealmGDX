# Result 1225_042014_weapons-slopesP1_gt3 (final, 04:35 UTC, by GT3)
- branch: claude/prod-living-waters @ 857a8862b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**857a8862b does not compile: world/grammar/voxel_craft.gd line 992** calls `set_voxel(Vector3i(...), 0)`; it wants x, y, z and the value. Everything that depends on VoxelCraft fails with it (the valley's session, the matter sites, water, weather).

**The rows below are 857a8862b with that one line mended in my copy,** nothing else: `p.vol.set_voxel(1 + (variant % 2) * 2, p.gy + tall, 1, 0)`.

**test_post_rail: 6 of 7, and the fences are without a fault.** Row Y is red for its sample alone: it wants more than 20 yards and paddocks, and this seed's settlements have 11 with a fence. In those 11 (110 posts, 180 m) every count of faults is 0, the ends too. Take a second seed, or 10 for the 20. The planted stair (F) is told: 500 of 752 pieces were posts.

**test_river_fall, test_settlement_dress, test_yard_animals, test_every_script_loads: green** (with the line mended).

**test_old_jetty: J1 is whole (cloth and plate, 5 places each, ashore in 2.5 s at most), three rows of J2 are red, all for their second half.** Pressed home under the boards he does come back the way he came (1.6 to 2.8 m in three seconds, 1.5 wanted) and reaches the open river in 6 to 8 s; but from there he is not ashore:
- cloth, from (-62.5, 30.2): in the river at (-67.4, 27.9), not ashore in 60 s; cloth, from (-61.9, 29.6): at (-67.6, 29.0), the same;
- plate, from (-62.5, 30.2): he gets no further than (-63.2, 29.7), ashore after 41.9 s; plate, from (-61.9, 29.6): right, 9.6 s from (-67.6, 28.9).
So it is not the jetty any more, it is the bank he picks from the open river at about (-67, 28): in plate he finds it from there, in cloth he does not.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_old_jetty, test_yard_animals

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 134 | 2.7 | 0 |
| test_old_jetty | **red** | 455 | 3.9 | 1 |
| test_post_rail | **red** | 43 | 3.3 | 1 |
| test_river_fall | PASS | 77 | 3.4 | 1 |
| test_settlement_dress | PASS | 75 | 2.5 | 2 |
| test_yard_animals | PASS | 71 | 3.9 | 1 |

test_old_jetty:
```
  [FAIL] J2 :: 0 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 2.1 m back in three seconds, at (-67.4, 27.9) after 7.8, ashore 60.0 s later
  [FAIL] J2 :: 0 kg, under the boards at (-61.9, 29.6), pressed home at (-61.58, -2.19, 29.82): 2.8 m back in three seconds, at (-67.6, 29.0) after 6.0, ashore 60.0 s later
  [FAIL] J2 :: 45 kg, under the boards at (-62.5, 30.2), pressed home at (-61.84, -2.19, 30.4): 1.6 m back in three seconds, at (-63.2, 29.7) after 8.0, ashore 41.9 s later
```

test_post_rail:
```
FAIL Y 11 yards and paddocks: 110 posts, 99 bays, 180 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
```

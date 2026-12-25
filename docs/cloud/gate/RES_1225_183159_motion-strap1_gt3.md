# Result 1225_183159_motion-strap1_gt3 (final, 18:36 UTC, by GT3)
- branch: claude/prod-motion-mount @ 9d35530ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_ride_pose, 55 of 61: all six red rows are STRAP, the leathers are too short under a rider.** Halt, left and right: 0.463 m long, 0.773 with nobody in the iron, so 0.31 m short; walk, trot, canter, gallop: 0.311 m off at worst, all four the same. KNEE, CLEAR, POST and GALLOP pass. test_saddle_fight and test_horse_ride (96 of 96) are green.

    [PASS] CLEAR :: control: a point under the saddle reads as inside her, one beside her as outside — 4.32 deep, 372 triangles
    [PASS] KNEE :: halt: the left knee is below its hip and the heel under the hip — knee 3.6 voxels below the hip, heel 1.0 voxels before it
    [PASS] KNEE :: halt: it is bent, not drawn up — 61 degrees
    [FAIL] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.773 with nobody
    [PASS] KNEE :: halt: the right knee is below its hip and the heel under the hip — knee 3.6 voxels below the hip, heel 1.0 voxels before it
    [PASS] KNEE :: halt: it is bent, not drawn up — 61 degrees
    [FAIL] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.773 with nobody
    [PASS] CLEAR :: walk: no point of the legs inside her — 0 of 2160 samples' points deeper than 0.1 voxel; deepest 0.00 (gait walk)
    [FAIL] STRAP :: walk: it stays that long — 0.311 m longer or shorter at worst
    [PASS] CLEAR :: trot: no point of the legs inside her — 0 of 2160 samples' points deeper than 0.1 voxel; deepest 0.00 (gait trot)
    [FAIL] STRAP :: trot: it stays that long — 0.311 m longer or shorter at worst
    [PASS] CLEAR :: canter: no point of the legs inside her — 0 of 450 samples' points deeper than 0.1 voxel; deepest 0.00 (gait canter)
    [FAIL] STRAP :: canter: it stays that long — 0.311 m longer or shorter at worst
    [PASS] CLEAR :: gallop: no point of the legs inside her — 0 of 2160 samples' points deeper than 0.1 voxel; deepest 0.00 (gait gallop)
    [FAIL] STRAP :: gallop: it stays that long — 0.311 m longer or shorter at worst
    [PASS] POST :: at the trot the rider rises and sits — hips over the seat 0.125 .. 0.225 m
    [PASS] GALLOP :: the forward seat: trunk folded forward — 47.4 deg
    [PASS] GALLOP :: the forward seat: off the saddle — 0.205 m

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | PASS | 41 | 2.9 | 1 |
| test_ride_pose | **red** | 41 | 3.1 | 0 |
| test_saddle_fight | PASS | 66 | 3.1 | 1 |

test_ride_pose:
```
  [FAIL] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.773 with nobody
  [FAIL] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.773 with nobody
  [FAIL] STRAP :: walk: it stays that long — 0.311 m longer or shorter at worst
  [FAIL] STRAP :: trot: it stays that long — 0.311 m longer or shorter at worst
  [FAIL] STRAP :: canter: it stays that long — 0.311 m longer or shorter at worst
  [FAIL] STRAP :: gallop: it stays that long — 0.311 m longer or shorter at worst
```

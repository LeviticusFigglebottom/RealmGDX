# Result 1225_195230_motion-strap5_gt9 (complete, by GT9)
- branch: claude/prod-motion-mount @ 346ef9c5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 19:56 UTC: test_ride_pose.** What is not named here is free.
Replaced by 1225_195918_motion-down2 (GT3 has it): stopped by hand before its verdict, so the row in the table says nothing.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ride_pose | 346ef9c5 | **FAIL** rc=-15 | 42 | 3.3 | 0 |

**test_ride_pose** @ 346ef9c5 (rc=-15, 42 s)
```
... last lines:
  [PASS] CLEAR :: walk: no point of the legs inside her — 0 of 2160 samples' points deeper than 0.1 voxel; deepest 0.00 (gait walk)
  [PASS] STIRRUP :: walk: both feet stay on their treads — worst 0.00 voxels
  [PASS] STRAP :: walk: it stays that long — 0.010 m longer or shorter at worst
  [PASS] SWORD :: walk: the drawn sword stays clear of her neck, chest and shoulders — deepest 0.00 voxels
  [PASS] CLEAR :: trot: no point of the legs inside her — 0 of 2160 samples' points deeper than 0.1 voxel; deepest 0.00 (gait trot)
  [PASS] STIRRUP :: trot: both feet stay on their treads — worst 0.00 voxels
  [PASS] STRAP :: trot: it stays that long — 0.010 m longer or shorter at worst
  [PASS] SWORD :: trot: the drawn sword stays clear of her neck, chest and shoulders — deepest 0.00 voxels
  [PASS] CLEAR :: canter: no point of the legs inside her — 0 of 450 samples' points deeper than 0.1 voxel; deepest 0.00 (gait canter)
  [PASS] STIRRUP :: canter: both feet stay on their treads — worst 0.00 voxels
  [PASS] STRAP :: canter: it stays that long — 0.010 m longer or shorter at worst
  [PASS] SWORD :: canter: the drawn sword stays clear of her neck, chest and shoulders — deepest 0.00 voxels
```

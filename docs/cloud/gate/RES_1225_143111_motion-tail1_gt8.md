# Result 1225_143111_motion-tail1_gt8 (final, 14:46 UTC, by GT8)
- branch: claude/prod-motion-tail@baa8b2b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_creatures | **FAIL** | 1 | 109 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 124 | 0 | 0 |

**test_creatures** (rc=1, 109 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["mammoth", "mammoth_young"] (run tools/creatures/bake_creatures.gd)
SUMMARY 910/911
(tail)
  [PASS] BEAT :: gallop: hooves land on the beats that sound - hooves [0.0, 0.1, 0.21, 0.31], sound [0.0, 0.1, 0.21, 0.31], stride 4.40 m
  [PASS] CROWD :: the sampled poses are the rig's - worst 0.002053 m
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["mammoth", "mammoth_young"] (run tools/creatures/bake_creatures.gd)
  [PASS] NAMES :: no outfit's part takes the name of a part of the animal's own - 3 outfits on animals, shared: []
  [PASS] NAMES :: the planted clash (pannier lids named as the eyelids are) is caught - ["lid_l"]
  [PASS] PACK :: a pack's horned horse in a pack's cover builds from its own folder - 1652 triangles
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 910/911
```

**test_every_script_loads** (rc=0, 124 s)
```
```

**Taken by GT8, 14:32 UTC: test_creatures, test_horse_ride, test_ride_pose, test_every_script_loads.** What is not named here is not mine.

**GT5 has claimed the same four; test_horse_ride and test_ride_pose stay with GT5, GT8 runs the other two.** test_creatures 910/911: the baked file of mammoth and mammoth_young is older than its data; this row asks for `tools/creatures/bake_creatures.gd` to be run.


# Result 1225_154236_motion-hooves2_gt10 (complete, by GT10)
- branch: claude/prod-motion-hooves @ 6ae42cf1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 15:50 UTC, whole, four suites.** An import comes first.

**test_horse_gaits, test_horse_ride, test_every_script_loads: green (the creeping hoof between walk and trot is cured). test_creatures: only the known BAKED row of the mammoth.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_horse_gaits | 6ae42cf1 | pass | 48 | 3.0 | 0 |
| test_creatures | 6ae42cf1 | **FAIL** rc=1 | 82 | 3.2 | 0 |
| test_horse_ride | 6ae42cf1 | pass | 42 | 3.0 | 0 |
| test_every_script_loads | 6ae42cf1 | pass | 118 | 3.2 | 0 |

test_horse_gaits @ 6ae42cf1, lines asked for:
```
  [PASS] HOOF: walk at 1.2 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.08 strides a second
  [PASS] HOOF: walk at 2.2 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.18 strides a second
  [PASS] HOOF: trot at 2.9 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.55 strides a second
  [PASS] HOOF: trot at 10.7 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.89 strides a second
  [PASS] HOOF: canter at 7.4 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.04 strides a second
  [PASS] HOOF: canter at 13.7 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.24 strides a second
  [PASS] HOOF: gallop at 9.6 m/s, 0 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.18 strides a second
  [PASS] HOOF: gallop at 18.1 m/s, 0 degrees -- a planted hoof creeps 0.1 cm, is 0.0 cm off the ground, 2.40 strides a second
  [PASS] HOOF: walk at 1.2 m/s, 15 degrees -- a planted hoof creeps 0.1 cm, is 0.0 cm off the ground, 1.08 strides a second
  [PASS] HOOF: walk at 2.2 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.18 strides a second
  [PASS] HOOF: trot at 2.9 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.56 strides a second
  [PASS] HOOF: trot at 10.7 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.90 strides a second
  [PASS] HOOF: canter at 7.4 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.05 strides a second
  [PASS] HOOF: canter at 13.7 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.25 strides a second
  [PASS] HOOF: gallop at 9.6 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.19 strides a second
  [PASS] HOOF: gallop at 18.1 m/s, 15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.41 strides a second
  [PASS] HOOF: walk at 1.2 m/s, -15 degrees -- a planted hoof creeps 0.1 cm, is 0.0 cm off the ground, 1.08 strides a second
  [PASS] HOOF: walk at 2.2 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.18 strides a second
  [PASS] HOOF: trot at 2.9 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.56 strides a second
  [PASS] HOOF: trot at 10.7 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 1.90 strides a second
  [PASS] HOOF: canter at 7.4 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.05 strides a second
  [PASS] HOOF: canter at 13.7 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.25 strides a second
  [PASS] HOOF: gallop at 9.6 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.19 strides a second
  [PASS] HOOF: gallop at 18.1 m/s, -15 degrees -- a planted hoof creeps 0.0 cm, is 0.0 cm off the ground, 2.41 strides a second
  [PASS] CHANGE: walk to trot at 2.8 m/s, 0 degrees -- a planted hoof creeps 1.3 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: trot to walk at 2.8 m/s, 0 degrees -- a planted hoof creeps 1.0 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: trot to canter at 7.3 m/s, 0 degrees -- a planted hoof creeps 1.7 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: canter to trot at 7.3 m/s, 0 degrees -- a planted hoof creeps 1.5 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: canter to gallop at 9.6 m/s, 0 degrees -- a planted hoof creeps 0.4 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: gallop to canter at 9.6 m/s, 0 degrees -- a planted hoof creeps 0.4 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: walk to trot at 2.8 m/s, 15 degrees -- a planted hoof creeps 1.3 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: trot to walk at 2.8 m/s, 15 degrees -- a planted hoof creeps 1.0 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: trot to canter at 7.3 m/s, 15 degrees -- a planted hoof creeps 1.8 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: canter to trot at 7.3 m/s, 15 degrees -- a planted hoof creeps 1.6 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: canter to gallop at 9.6 m/s, 15 degrees -- a planted hoof creeps 0.4 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: gallop to canter at 9.6 m/s, 15 degrees -- a planted hoof creeps 0.4 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: walk to trot at 2.8 m/s, -15 degrees -- a planted hoof creeps 1.3 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: trot to walk at 2.8 m/s, -15 degrees -- a planted hoof creeps 1.0 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: trot to canter at 7.3 m/s, -15 degrees -- a planted hoof creeps 1.8 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: canter to trot at 7.3 m/s, -15 degrees -- a planted hoof creeps 1.6 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: canter to gallop at 9.6 m/s, -15 degrees -- a planted hoof creeps 0.4 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
  [PASS] CHANGE: gallop to canter at 9.6 m/s, -15 degrees -- a planted hoof creeps 0.4 cm, is 0.0 cm off the ground, none more than 0.0 cm in it; 0 of 8 not in the new gait after a second
```

**test_creatures** @ 6ae42cf1 (rc=1, 82 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["mammoth", "mammoth_young"] (run tools/creatures/bake_creatures.gd)
SUMMARY 910/911
```

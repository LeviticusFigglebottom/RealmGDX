# Result 1224_205625_weapons_gt3 (part, 1 to come, 21:03 UTC, by GT3)
- branch: claude/prod-weapons-aim @ dde271ad4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

GT3 has test_z_first_hour and test_every_script_loads; the eight others are GT10's (_gt10), which named them first.

**dde271ad does not hold the playtest's bake 80000c22** (it stands on 31225bab): whoever joins it into claude/pc-playtest3 must keep that bake's shipped_cache; if voxel_rig.gd counts for the bake's key, test_shipped_cache will say so.

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 124 | 2.2 | 2 |

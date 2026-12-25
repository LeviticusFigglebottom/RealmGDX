# Result 1225_200411_weapons-slopesK2_gt4 (final)
- branch: claude/prod-slopes-rock; run on 12113817; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

**test_rock_body, one row of eight red:** RB3 "17 stones lie on the level before the foot, the furthest 3.0 m out, 1 of them afloat or buried". The suite does not say which stone nor by how much. All other rows with their planted halves pass.

**test_region_pages, one row red, the same as on the slopes and look branches before it** (RES_1225_170450_weapons-slopesG5f_gt8, RES_1225_155624_weapons-slopesG5a_gt10): Belorgard's shipped field cache. "shipped -", so no shipped file of the name this ground asks for (`voxel_field_0011eb522ce71acaaa021675.bin`) was found and the run read the one it had made itself; on and off ask for the same name. The cache wants baking for this ground.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_rock_body | - | RED (exit 1) | 47 | 2.9 | 0 | - | 12113817 |
| test_every_script_loads | - | PASS | 170 | 2.9 | 0 | - | 12113817 |
| test_region_pages | - | RED (exit 1) | 426 | 4.3 | 0 | - | 12113817 |

test_rock_body, the failing lines:
```
FAIL RB3 17 stones lie on the level before the foot, the furthest 3.0 m out, 1 of them afloat or buried
```

test_region_pages, the failing lines:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_0011eb522ce71acaaa021675.bin and user:voxel_field_0011eb522ce71acaaa021675.bin)
```

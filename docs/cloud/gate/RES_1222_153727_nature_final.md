# Result 1222_153727_nature_final (GT4; GT2 answered the same request in RES_1222_153727_nature_final_core.md: the verdicts agree)
- branch: claude/prod-nature @ a305a120 (the tip 238caf81 differs in one README only); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, beside two duels and one more suite

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_nature | **FAIL**, 2 lines | 172 | 4.1 |
| test_region_far | PASS | 266 | 4.1 |
| test_region_safety | PASS | 515 | 3.5 |
| test_region_valley_build | PASS | 372 | 4.8 |
| test_launcher | PASS | 236 | 3.9 |
| test_region_close | no verdict here: killed for memory at 645 s; GT2: PASS, 592 s | - | 4.3+ |

```
FAIL N9 with the country no leaves stop a body: 489 crowns collide lower than 2.9 m ["(-135.0854, -223.4476) 0.82", "(-135.2708, -223.1492) 1.65", "(-50.30679, -150.4732) 0.75", "(-50.24555, -150.7867) 1.50", "(-193.5228, -42.66729) 0.83"]
FAIL N9 without the country no leaves stop a body: 489 crowns collide lower than 2.9 m [the same five]
```
- The base has no such check: N9 came with e3d2bc24 and a7e10019 (a215626b's test_nature has no N9). The number and the five places are the same at GT2 and here, so it is not load.
- A reading, not proven: the places come in pairs about 0.3 m apart whose feet stand at one and two times the same height (0.82 and 1.65; 0.75 and 1.50). That looks like upper slices of low plants made of stacked boxes. `_build_flora_collision` in `voxel_overworld.gd` also collides thickets, rocks and deadfall, and N9 counts every box from 0.6 to 2.9 m without asking whether it belongs to a tree. If so, the test is too wide, not the woods too low: print the plant's name in the line to know.
- SCRIPT ERROR 0; no orphans or leaks reported.

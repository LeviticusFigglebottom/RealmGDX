# Result 1223_142348_dungeons (final, 15:14 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@fddef41d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| op_lint | 0 | 125 | 0 | 0 |
| test_site_closed | 1 | 979 | 0 | 0 |

**op_lint** (rc=0, 125 s)
```
```

**test_site_closed** (rc=1, 979 s)
```
PASS lines: 1
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] CL1 17 levels of the hand-made places; open: borrowed_supper level 0: 1361 voxels, (54, 127, 62) to (563, 127, 533) of (740, 128, 630), way in (110, 56, 330)
  [FAIL] CL2 108 levels of the kinds; open: beast_nest t1 level 0: 1046 voxels, (77, 127, 87) to (554, 127, 336) of (732, 128, 732), way in (132, 24, 364); beast_nest t4 level 0: 2076 voxels, (136, 127, 117) to (898, 127, 660) of (968, 128, 732), way in (600, 24, 604); cave t1 level 0: 1404 voxels, (88, 127, 164) to (917, 127, 735) of (1048, 128, 792), way in (395, 24, 649); cave t4 level 0: 2279 voxels, (118, 127, 163) to (890, 127, 955) of (1048, 128, 1048), way in (655, 24, 906); dragon_roost t1 level 0: 1732 voxels, (91, 127, 78) to (716, 127, 736) of (792, 128, 792), way in (141, 24, 654); dragon_roost t4 level 0: 3176 voxels, (96, 127, 114) to (707, 127, 912) of (792, 128, 1048), way in (140, 24, 907); fey_hollow t1 level 0: 1360 voxels, (77, 127, 121) to (705, 127, 663) of (984, 128, 744), way in (140, 24, 610); fey_hollow t4 level 0: 3204 voxels, (70, 127, 65) to (917, 127, 869) of (984, 128, 984), way in (849, 24, 852); lair t1 level 0: 1739 voxels, (100, 127, 246) to (699, 127, 887) of (1048, 128, 1048), way in (654, 24, 909); lair t4 level 0: 1776 voxels, (84, 127, 68) to (447, 127, 697) of (536, 128, 792), way in (395, 24, 651); sewer t1 level 0: 129 voxels, (394, 127, 108) to (612, 127, 643) of (968, 128, 968), way in (130, 24, 366); sewer t4 level 0: 400 voxels, (95, 127, 165) to (1111, 127, 595) of (1204, 128, 732), way in (602, 24, 602)
  [PASS] CL3 planted: one voxel out of the floor's underside is found
SUMMARY: 1/3 PASS, 2 FAIL
```

byhand_pure is the test as pushed with REALM_PZ_PURE=1 (PH0 to PH5). PH6 runs one process a seed (s1 to s12) and one a hand-made place, from a copy that builds only the seed it plays and leaves PH0 to PH5 to byhand_pure; the play is unchanged. test_site_dungeon_play with `--seeds 2`.

op_lint: 0 open operators; no script errors so far. **test_site_closed CL1 is red** at the first hand-made place: borrowed_supper, level 0, is open by 1361 voxels, (54, 127, 62) to (563, 127, 533) of (740, 128, 630), the way in at (110, 56, 330): all in the topmost layer, y 127 of 128, so it is the roof that is missing there. The suite goes on.

**test_site_closed is done: 13 of 125 levels are open, and all in the same way.** CL2: beast_nest, cave, dragon_roost, fey_hollow, lair and sewer, each at both tiers it was asked for, only on level 0, only in the topmost layer (y 127 of 128). CL1: borrowed_supper level 0, the same layer. The other kinds, all deeper levels, and the other sixteen hand-made levels are closed; the plant (CL3) is found. So the first level of these places has rooms cut right up through the block's top: level 0 wants more rock above it, or a lower ceiling.

**Final as far as it goes:** what had not begun is replaced by 1223_150917 (8ecc7f9d) and runs there.



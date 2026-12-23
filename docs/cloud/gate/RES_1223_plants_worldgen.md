# Result 1223_plants_worldgen (final, 18:11 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5e8b96115; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The proof holds: between cf221e33 and 5e8b9611 one single plant moved in each list, only in height, and both stand by the mended ground. No row is FAR.**

```
voxel: 11262 stand as before, 1 do not; FAR 0
live: 6243 stand as before, 1 do not; FAR 0
```

All rows (near=6):

```
voxel moved 1|2|birch_a (-52.69, 1.08, 30.88) -> (-52.69, 1.06, 30.88); 5.1 m from STANDS
live moved 1|2|hazel (-56.44, -0.26, 30.31) -> (-56.44, -0.71, 30.31); 2.0 m from STANDS
```

So a birch stands 2 cm lower and a hazel 45 cm lower; the stand they are measured from is the gravel one at (-57.25, 28.5).

**The digests, all four as they must be:**

| commit | voxel | live |
|---|---|---|
| cf221e33 | 43b1a745af026ff2/11263 | 829c40999256fe37/6244 |
| 5e8b9611 | 646e12a82cf9529d/11263 | f01f36db5515c65d/6244 |

The live ones are the old and the new pin of the woods, too.

**The tool** (4539f920) ran as it is on 5e8b9611, nothing mended. On cf221e33 I changed one line, the path of the preload, so that it reads the test file of 5e8b9611 laid beside the old one, which does not parse there. Scratch copies, uncommitted, removed.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| compare_near_6 | PASS | 37 | 2.2 | 3 |
| list_on_5e8b9611 | PASS | 132 | 2.9 | 2 |
| list_on_cf221e33 | PASS | 172 | 2.6 | 3 |

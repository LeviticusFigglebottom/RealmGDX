# Result 1230_200922_dungeons-mount_gt11b (whole, 20:32 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29-z @ c0846200dd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

GT12 and GT7 have the request; here only the reason why the slot does not stand.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| zz_probe_dungeon_mount | c0846200dd | RED | 441 | 6.6 | 0 | 3 | 1 |

### zz_probe_dungeon_mount, run 1: RED (exit 1)
```
[FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
[FAIL] SM8 unmounting every level leaves no site node and no orphan Chunk_176 (CollisionShape3D), Chunk_90 (CollisionShape3D), Chunk_392 (CollisionShape3D), Chunk_54 (CollisionShape3D), DungeonSlot_11 (Node3D), Chunk_346 (CollisionShape3D), Chunk_171 (CollisionShape3D), Chunk_172 (CollisionShape3D), Chunk_175 (CollisionShape3D), Chunk_137 (CollisionShape3D), Chunk_138 (CollisionShape3D), Chunk_139
[FAIL] SM8 two planted orphans are both counted (Chunk_176 (CollisionShape3D), Chunk_90 (CollisionShape3D), Chunk_392 (CollisionShape3D), Chunk_54 (CollisionShape3D), DungeonSlot_11 (Node3D), Chunk_346 (CollisionShape3D), Chunk_171 (CollisionShape3D), Chunk_172 (CollisionShape3D), Chunk_175 (CollisionShape3D), Chunk_137 (CollisionShape3D), Chunk_138 (CollisionShape3D), Chunk_139 (CollisionShape3D)
SUMMARY: 22/25 PASS, 3 FAIL
--- last lines
  [PASS] SM9 no site levels with the region off; the barrow stands
SUMMARY: 22/25 PASS, 3 FAIL
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### zz_probe_dungeon_mount, run 1: the lines asked for (16)
```
PROBE walk not ok: site site_11 kind dragon_roost preset  seed 95128562 level 0 | { &"ok": false, &"violations": ["UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)"], &"reached_cells": 155198, &"reached_rooms": { "L0R00": 22517, "L0R01": 17143, "L0R02": 36255, "L0R03": 15441, "L0R04": 16493, "L0R05": 21143 }, &"min_headroom": 32, &"stands": 158429, &"roi_columns": 308284, &"ms": { &"grid": 3610.63, &"grid_phases": [178.469, 1405.413, 1926.043], &"flood": 137.68, &"checks": 226.224, &"total": 3974.534 } }
     slot 1 entrance_site_1: site site_1 level 0 of 1, 1178 chunks, reach 210867, walk_ok true, 11 occupants, 82 lights
     slot 2 entrance_site_2: site site_2 level 0 of 2, 529 chunks, reach 138313, walk_ok true, 3 occupants, 45 lights
     slot 3 entrance_site_3: site site_3 level 0 of 1, 851 chunks, reach 209768, walk_ok true, 7 occupants, 62 lights
     slot 4 entrance_site_4: site site_4 level 0 of 1, 874 chunks, reach 257401, walk_ok true, 11 occupants, 96 lights
     slot 5 entrance_site_5: site site_5 level 0 of 3, 1178 chunks, reach 238751, walk_ok true, 14 occupants, 92 lights
     slot 6 entrance_site_6: site site_6 level 0 of 3, 368 chunks, reach 161841, walk_ok true, 3 occupants, 58 lights
     slot 7 entrance_site_7: site site_7 level 0 of 2, 594 chunks, reach 199288, walk_ok true, 4 occupants, 88 lights
     slot 8 entrance_site_8: site site_8 level 0 of 2, 529 chunks, reach 147974, walk_ok true, 9 occupants, 33 lights
     slot 9 entrance_site_9: site site_9 level 0 of 3, 368 chunks, reach 125348, walk_ok true, 8 occupants, 37 lights
     slot 10 entrance_site_10: site site_10 level 0 of 2, 644 chunks, reach 188737, walk_ok true, 5 occupants, 72 lights
     slot 11 entrance_site_11: site site_11 level 0 of 3, 561 chunks, reach 155198, walk_ok false, 4 occupants, 50 lights
     slot 12 entrance_site_12: site site_12 level 0 of 6, 496 chunks, reach 144139, walk_ok true, 3 occupants, 30 lights
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
PROBE walk not ok: site site_11 kind dragon_roost preset  seed 95128562 level 0 | { &"ok": false, &"violations": ["UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)"], &"reached_cells": 155198, &"reached_rooms": { "L0R00": 22517, "L0R01": 17143, "L0R02": 36255, "L0R03": 15441, "L0R04": 16493, "L0R05": 21143 }, &"min_headroom": 32, &"stands": 158429, &"roi_columns": 308284, &"ms": { &"grid": 1401.469, &"grid_phases": [51.588, 718.608, 601.763], &"flood": 160.598, &"checks": 134.092, &"total": 1696.159 } }
PROBE walk not ok: site site_11 kind dragon_roost preset  seed 95128562 level 0 | { &"ok": false, &"violations": ["UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)"], &"reached_cells": 155198, &"reached_rooms": { "L0R00": 22517, "L0R01": 17143, "L0R02": 36255, "L0R03": 15441, "L0R04": 16493, "L0R05": 21143 }, &"min_headroom": 32, &"stands": 158429, &"roi_columns": 308284, &"ms": { &"grid": 1656.317, &"grid_phases": [86.727, 893.746, 646.677], &"flood": 84.846, &"checks": 68.468, &"total": 1809.631 } }
```

**On c0846200 the reason is another one than on 6655e0bec7, and GT7 had it first (on e92107fb):** slot 11, site_11, is there the dragon's roost (kind dragon_roost, no preset, seed 95128562), level 0. SiteDungeonWalk.lint: `UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)`: the set piece of room L0R04 cannot be reached. The six rooms of the level themselves are.

My first word here, the narrow stair K00 of made_pumps_1, is true of 6655e0bec7 only (RES_1230_180509_preview-dungeons_gt11b.md): the same seed lays another place there. **Take no notice of it for this sha.** The row is a scratch copy that prints what the walk says; nothing else is changed in it.

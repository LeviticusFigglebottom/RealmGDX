# Result 1231_224248_weapons-roomx_gt8 (part, 3 to come, 22:51 UTC, by GT8)
- branch: claude/prod-weapons-p8@aa85623f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_room_lens | **FAIL** | 2 | 186 | 0 | 0 |
| test_tall_foe_in_hall | **FAIL** | 2 | 55 | 0 | 0 |

**test_room_lens** (rc=2, 186 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 165 of 1525 ticks
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 193 of 1525 ticks
(tail)
  [PASS] RL6 :: into the niche and out: 0 changes, now 0.0
  [PASS] RL1 :: the Flagon's upper floor: 2427 ticks, his own eyes 0 %, 0 changes (0 while he looks round) 
  [PASS] RL2 :: the Flagon's upper floor: cut in 0 ticks 
  [PASS] RL2 :: the Flagon's upper floor: in the middle of the picture in 181 of 2427 ticks
  [PASS] RL3 :: the Flagon's upper floor: at most 0.34 m in a tick (to the passage after 1.78 s)
       planted: a small house: 1506 ticks, his own eyes 58 %, 9 changes (8 while he looks round) looks round at the corner by the post after 0.72 s: in the picture; looks round at the corner by the post after 1.48 s: his eyes; to the end wall after 0.37 s: in the picture; looks round at the end wall
  [PASS] RL7 :: planted: the lens of before is seen to change or to cut him
ROOM LENS: 22 checks, 2 failed
```

**test_tall_foe_in_hall** (rc=2, 55 s)
```
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
(tail)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: { "his crest": (-0.64, 1.07) } (arm 0.7, lens 3.1 up, pitch -0.76, fov 62, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.29, -1.84) } (arm 0.3, lens 2.6 up, pitch -0.56, fov 61, tight true)
       corner, 1.5 m, 2.5 tall: { "soles": (0.19, -1.1), "his crest": (-0.6, 1.16) } (arm 0.3, lens 2.3 up, pitch -0.62, fov 77, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (0.26, -1.77), "head": (0.48, -1.17) } (arm 0.3, lens 2.9 up, pitch -0.58, fov 64, tight true)
       corner, 3.0 m, 2.5 tall: { "soles": (0.19, -1.1), "his crest": (-0.86, 1.16) } (arm 0.3, lens 2.3 up, pitch -0.64, fov 75, tight true)
  [PASS] TF4 :: planted: 16 of 24 not whole
TALL FOE IN HALL: 7 checks, 2 failed
```

**Taken by GT8, 22:44 UTC: test_room_lens, test_whole_or_gone, test_room_lens_places, test_tight_camera, test_tall_foe_in_hall.** What is not named here is free.

**test_room_lens: NEW red on aa85623f, green on d64432c0 (room9, the same box, an hour before).** RL2 in a small house: he stands in the middle of the picture in 193 (own view) and 165 (without) of 1525 ticks; on room9 111 and 91. So it came with this one commit, "into a wall only with the view square from it, the other shoulder first".


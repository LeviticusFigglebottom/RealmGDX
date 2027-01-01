# Result 0101_124617_weapons-full7-p8_gt8 (part, 1 to come, 13:07 UTC, by GT8)
- branch: claude/prod-weapons-lens-0746@f53def45; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_flagon_upper | PASS | 0 | 63 | 0 | 0 |
| test_gear_through_play | PASS | 0 | 47 | 0 | 0 |
| test_near_things | PASS | 0 | 126 | 0 | 0 |
| test_open_shoulder | PASS | 0 | 98 | 0 | 0 |
| test_room_lens_places | **FAIL** | 1 | 1 | 1 | 0 |
| test_tall_foe_in_hall | **FAIL** | 1 | 47 | 0 | 0 |

**test_flagon_upper** (rc=0, 63 s)
```
```

**test_gear_through_play** (rc=0, 47 s)
```
```

**test_near_things** (rc=0, 126 s)
```
SUMMARY: 7/7 PASS, 0 FAIL
```

**test_open_shoulder** (rc=0, 98 s)
```
```

**test_room_lens_places** (rc=1, 1 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/visual_audit/close_lens_film.gd".
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/visual_audit/close_lens_film.gd".
          at: GDScript::reload (res://actors/player/tests/test_room_lens_places.gd:1)
ERROR: Failed to load script "res://actors/player/tests/test_room_lens_places.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_tall_foe_in_hall** (rc=1, 47 s)
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.06, 0.52) } (arm 1.9, lens 2.8 up, pitch -0.66, fov 61, tight true)
(tail)
       back to the side wall, 3.0 m, 2.1 tall: both whole (arm 3.1, lens 2.8 up, pitch -0.34, fov 61, tight true)
       back to the side wall, 3.0 m, 2.5 tall: { "his crest": (-0.64, 1.07) } (arm 0.7, lens 3.1 up, pitch -0.76, fov 62, tight true)
       corner, 1.5 m, 2.1 tall: { "soles": (0.26, -1.04), "his soles": (-0.4, -1.36) } (arm 2.4, lens 2.7 up, pitch -0.33, fov 61, tight true)
       corner, 1.5 m, 2.5 tall: both whole (arm 0.7, lens 3.1 up, pitch -0.76, fov 61, tight true)
       corner, 3.0 m, 2.1 tall: { "soles": (0.43, -1.14), "his soles": (-0.78, -1.28), "his crest": (-1.05, -0.01) } (arm 2.4, lens 2.8 up, pitch -0.34, fov 61, tight true)
       corner, 3.0 m, 2.5 tall: { "his crest": (-1.53, 0.71) } (arm 0.9, lens 3.2 up, pitch -0.82, fov 61, tight true)
  [PASS] TF4 :: planted: 16 of 24 not whole
TALL FOE IN HALL: 7 checks, 1 failed
```

**Taken by GT8, 12:54 UTC: test_room_lens_places, test_room_lens, test_tall_foe_in_hall, test_near_things, test_gear_through_play, test_open_shoulder, test_flagon_upper.** What is not named here is free.


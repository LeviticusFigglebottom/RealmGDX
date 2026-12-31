# Result 1231_192012_weapons-p8e_gt5 (partial, 20:40 UTC, by GT5; 8 of 12)
- taken by GT5, 2026-12-31 19:25 UTC
- branch: claude/prod-weapons-p8 @ 1973f33f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_whole_or_gone | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_tight_camera | PASS | 121 | 3.4 | 0 | 0 |
| test_whole_or_gone_second_hips_renamed | **red** (exit 8) | 193 | 3.4 | 0 | 0 |
| test_wall_camera | PASS | 77 | 3.4 | 0 | 0 |
| test_near_things | PASS | 145 | 3.8 | 0 | 0 |
| test_tall_foe_in_hall | **red** (exit 6) | 62 | 3.4 | 0 | 0 |
| test_lock_choice | PASS | 64 | 3.4 | 0 | 0 |
| test_big_foe_camera | PASS | 104 | 3.4 | 0 | 0 |

Still to come: test_lock_sight, test_camera_lock_mouse, test_hero_framing, test_actor_fade_and_stick, test_combat_blow_order

### test_whole_or_gone: failing lines
```
SCRIPT ERROR: Parse Error: There is already a variable named "hips" declared in this scope.
```

### test_whole_or_gone_second_hips_renamed: failing lines
```
  [FAIL] WG4 :: a host without one: 1 ticks, the worst: 0.49 m, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 3.95
  [FAIL] WG7 :: a host without one: 224 ticks, the worst: 2.18 s on end, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 3.95
  [FAIL] WG5 :: a host without one: in the corner the view is his own 0.00, his hands false
  [FAIL] WG7 :: the Flagon's upper floor, a host without one: 18 ticks, the worst: 0.42 s on end, looks round in the passage after 0.00 s, own view 0.00, faded 0.00, arm 4.00
  [FAIL] WG4 :: a host with its own view: 1 ticks, the worst: 0.49 m, into the corner after 0.00 s, own view 0.00, faded 0.00, arm 3.25
  [FAIL] WG7 :: a host with its own view: 234 ticks, the worst: 2.33 s on end, into the corner after 0.02 s, own view 0.00, faded 0.00, arm 3.25
  [FAIL] WG5 :: a host with its own view: in the corner the view is his own 0.00, his hands false
  [FAIL] WG7 :: the Flagon's upper floor, a host with its own view: 23 ticks, the worst: 0.50 s on end, looks round in the passage after 0.02 s, own view 0.00, faded 0.00, arm 3.25
```

### test_tall_foe_in_hall: failing lines
```
  [FAIL] TF1 :: a host without one: 10 of 24 not whole: across, 1.5 m, 2.1 tall: { "soles": (-0.29, -1.17) } (arm 1.9, lens 2.7 up, pitch -0.38, fov 61, tight true)
  [FAIL] TF2 :: a host without one: 309 of 1238 ticks, at most 1.60 s on end ({ "soles": (0.24, -1.01) })
  [FAIL] TF3 :: a host without one: at most 100 % ceiling
  [FAIL] TF1 :: a host with its own view: 8 of 24 not whole: back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.31, -1.25), "his soles": (0.37, -1.05) } (arm 1.7, lens 2.6 up, pitch -0.37, fov 61, tight true)
  [FAIL] TF2 :: a host with its own view: 322 of 1238 ticks, at most 1.38 s on end ({ "soles": (0.25, -1.01) })
  [FAIL] TF3 :: a host with its own view: at most 100 % ceiling
```

## Notes
- test_every_script_loads: it runs on 927a34ee (RES_1231_190201_weapons-lock_gt5); only player_controller.gd and one test changed since, and every suite here loads the first.
- test_every_script_loads runs on 927a34ee instead (RES_1231_190201_weapons-lock_gt5); since then only player_controller.gd and one test changed.
- **test_whole_or_gone does not load on 1973f33f: 'There is already a variable named "hips"', line 207 (the first stands in line 191).** No verdict on the game. It runs once more with the second one renamed in lines 207 to 209, in a copy, nothing else touched: row test_whole_or_gone_second_hips_renamed.
- With the name mended test_whole_or_gone gives 21 of 29. Red: WG4 (0.49 m, 0.45 allowed) and WG5 in both hosts (in the corner the view is no longer his own), WG7 in both hosts and on the Flagon's upper floor (up to 2.33 s on end as he goes into the corner). None of this is in the file as pushed: it does not load.
- The other ten suites run on 6906f475, the lane's newest commit (the lens under a roof is in it); only tight_camera and the two whole_or_gone rows are of 1973f33f. test_whole_or_gone on 6906f475 is asked in 1231_195516_weapons-places.
- test_tall_foe_in_hall: 1 of 7 green (the planted one). This is its first verdict anywhere: it came with 1724f09a and stands on no older build. Both hosts alike: TF1 8 and 10 of 24 places not whole, mostly soles below the picture (y -1.0 to -1.25); TF2 about a quarter of the ticks, up to 1.60 s on end; TF3 the picture is at worst all ceiling.

# Result 1231_192012_weapons-p8e_gt5 (FINAL, 20:52 UTC, by GT5; 13 of 12)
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
| test_camera_lock_mouse | **red** (exit 3) | 57 | 3.1 | 0 | 0 |
| test_hero_framing | PASS | 1 | 0.0 | 0 | 0 |
| test_actor_fade_and_stick | PASS | 62 | 3.2 | 0 | 0 |
| test_combat_blow_order | PASS | 225 | 4.4 | 0 | 0 |
| test_lock_sight | PASS | 707 | 3.7 | 0 | 0 |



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

### test_camera_lock_mouse: failing lines
```
    ok with the offset the hero sits left of centre (-0.40 m in camera space)
    ok aim_ray() is the lens through the screen centre
    ok interior: the lens stands 3.30 m behind him, 2.18 m up
    ok interior: a wall 1 m at his back keeps the lens on his side of it (0.56 m back)
    ok interior: against the wall the lens is at eye height, not under the ceiling (1.97 m up)
    ok interior: it looks where the player looks, not down on his helmet (-0.33 against -0.24)
    ok interior: his own view (head on no layer the lens draws) only with the lens under 1.0 m behind his head (round eleven, lead: was 0.8) (2.28 m, own view false)
    ok interior: nothing stands between the lens and the foe
    ok interior: the lock takes the foe with the lens against the wall
    ok interior: 2.5 s on it still holds, the lens 80 degrees off their line and still inside the wall
    ok interior: with room again it is behind him, 3.30 m back and 2.43 m up
    ok interior: the foe on him stands 8.9 degrees clear of his head (it was hidden behind it)
    ok interior: the view is turned 17 degrees and his aim 0.0; planted: the lens's own ray would miss by the first
    ok interior: drawing a bow brings the lens back to his aim (0.0 degrees off)
CAMERA, LOCK-ON, CURSOR: 63 checks, 3 failed
```

## Notes
- test_every_script_loads: it runs on 927a34ee (RES_1231_190201_weapons-lock_gt5); only player_controller.gd and one test changed since, and every suite here loads the first.
- test_every_script_loads runs on 927a34ee instead (RES_1231_190201_weapons-lock_gt5); since then only player_controller.gd and one test changed.
- **test_whole_or_gone does not load on 1973f33f: 'There is already a variable named "hips"', line 207 (the first stands in line 191).** No verdict on the game. It runs once more with the second one renamed in lines 207 to 209, in a copy, nothing else touched: row test_whole_or_gone_second_hips_renamed.
- With the name mended test_whole_or_gone gives 21 of 29. Red: WG4 (0.49 m, 0.45 allowed) and WG5 in both hosts (in the corner the view is no longer his own), WG7 in both hosts and on the Flagon's upper floor (up to 2.33 s on end as he goes into the corner). None of this is in the file as pushed: it does not load.
- The other ten suites run on 6906f475, the lane's newest commit (the lens under a roof is in it); only tight_camera and the two whole_or_gone rows are of 1973f33f. test_whole_or_gone on 6906f475 is asked in 1231_195516_weapons-places.
- test_tall_foe_in_hall: 1 of 7 green (the planted one). This is its first verdict anywhere: it came with 1724f09a and stands on no older build. Both hosts alike: TF1 8 and 10 of 24 places not whole, mostly soles below the picture (y -1.0 to -1.25); TF2 about a quarter of the ticks, up to 1.60 s on end; TF3 the picture is at worst all ceiling.
- **test_camera_lock_mouse, 60 of 63 on 6906f475; it was green on 0d01e58d here, so these came since.** The three rows, which the table cannot show by itself: (2. lock-on) 'behind, beyond 15 m and 45 degrees off are not acquired'; (3. camera) 'a wall 1.5 m behind: the boom is 2.74 m on the first frame'; 'nothing between the hero's head and the lens'. The first belongs to the new choice of the lock (927a34ee), the other two to the lens under a roof (2485b0a3), by their subject; not traced further.

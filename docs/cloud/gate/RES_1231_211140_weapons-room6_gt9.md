# Result 1231_211140_weapons-room6_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ d22897e2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:13 UTC: test_room_lens, test_whole_or_gone, test_tight_camera, test_wall_camera, test_big_foe_camera.** What is not named here is free.

**test_tight_camera was green on 1973f33f (1231_192012_weapons-p8e_gt5) and is red on d22897e2; its file has not changed in between, so the room lens did it.** TC4: in a shaft of 0.9 m and of 1.5 m, indoors, his back to the wall, the view is no longer his own (0.00) and the lens stands in the wall. TC3's planted fault is not seen any more (0.77 m). Either the lens is wrong in a shaft, or the test asks for the older rule: that is for the lane to say.

**test_whole_or_gone: WG8 went back.** On fb4f15ba it had one row (0.42 s, upper floor only); on d22897e2 it has four: down and back in the small house a near wall holds 38 % of the picture for 2.45 s on end again (as on 95d85273), and on the upper floor for 0.67 to 0.73 s. What mended test_room_lens here (green now, it was red on fb4f15ba) and this pull against each other.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | d22897e2 | pass | 180 | 3.6 | 0 |
| test_whole_or_gone | d22897e2 | **FAIL** rc=4 | 170 | 3.6 | 0 |
| test_tight_camera | d22897e2 | **FAIL** rc=3 | 102 | 3.6 | 0 |
| test_wall_camera | d22897e2 | pass | 52 | 3.6 | 0 |
| test_big_foe_camera | d22897e2 | pass | 64 | 3.6 | 0 |

**test_whole_or_gone** @ d22897e2 (rc=4, 170 s)
```
  [FAIL] WG8 :: a host without one: 153 ticks, the worst: 2.45 s on end, 38 % of it, down and back after 2.80 s, own view 0.00, faded 0.00, arm 1.43
  [FAIL] WG8 :: the Flagon's upper floor, a host without one: 48 ticks, the worst: 0.73 s on end, 38 % of it, to the passage after 1.77 s, own view 0.00, faded 0.00, arm 1.99
  [FAIL] WG8 :: a host with its own view: 146 ticks, the worst: 2.45 s on end, 38 % of it, down and back after 2.80 s, own view 0.00, faded 0.00, arm 1.43
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 27 ticks, the worst: 0.67 s on end, 35 % of it, to the merchant's room after 1.12 s, own view 0.00, faded 0.00, arm 1.67
WHOLE OR GONE: 29 checks, 4 failed
```

**test_tight_camera** @ d22897e2 (rc=3, 102 s)
```
  [FAIL] TC3 :: planted, always drawn: 0.77 m
  [FAIL] TC4 :: 0.9 m shaft, indoors, his back: his own view 0.00, the walls cut 1.00
  [FAIL] TC4 :: 1.5 m shaft, indoors, his back: his own view 0.00, the walls cut 1.00
TIGHT CAMERA: 37 checks, 3 failed
```

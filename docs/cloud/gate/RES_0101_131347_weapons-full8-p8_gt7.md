# RES 0101_131347_weapons-full8-p8_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 13:48 UTC. claude/prod-weapons-lens-0813 2c9688624. **Taken by GT7, 13:16 UTC: test_room_lens, test_room_lens_places, test_tall_foe_in_hall.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_room_lens_places:** RP2 and RP6, only in the delve: his own eyes 8 % of the time, 7 changes. **test_tall_foe_in_hall:** one row of TF1: in the corner, 3.0 m off and 2.1 m tall, 1 of 24 is not whole (his crest is out of the picture at the side, -1.06). The rest is green.

## Red
- `test_room_lens_places` rc 2, 280 s, 0 SCRIPT ERROR, peak 5292 MB, 1 beside at start
    - [FAIL] RP2 :: delve: 7 changes, his own eyes 8 % 1092 out at -33.4/0.0/-3.3 yaw 80 O arm 1.52 of 1.92 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +14, belt 0.90 of 0.89 up, lens 1.44 up, 0.16 off | 1324 out at -34.2/0.0/-3.2 yaw 404 O arm 0.30 of 2.13 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +15, belt 0.90 of 0.89 up, lens 1.42 up, 0.15 off | 1522 out at -31.6/0.0/-0.0 yaw 2
    - [FAIL] RP6 :: delve: his own eyes 8 %, and a wall all the picture in 0 ticks 1092 out at -33.4/0.0/-3.3 yaw 80 O arm 1.52 of 1.92 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +14, belt 0.90 of 0.89 up, lens 1.44 up, 0.16 off | 1324 out at -34.2/0.0/-3.2 yaw 404 O arm 0.30 of 2.13 hips 0.00/0.00 own 1.0 mix 0.0, pitch -0.15 of -0.15, fov 62 of +15, belt 0.90 of 0.89 up, lens 1.42 up, 0.15 off | 1522
- `test_tall_foe_in_hall` rc 1, 38 s, 0 SCRIPT ERROR, peak 3609 MB, 1 beside at start
    - [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.06, 0.52) } (arm 1.9, lens 2.8 up, pitch -0.66, fov 61, tight true, turned 0.30 at big 0.60, half the picture 0.89, his crown at 0.58, its at -0.89)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_room_lens | 2c9688624 | pass | 386 | 3.6 | 0 |

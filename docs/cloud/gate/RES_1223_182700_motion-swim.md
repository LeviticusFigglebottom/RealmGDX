# Result 1223_182700_motion-swim (final, 02:50 UTC, by GT3)
- branch: claude/prod-motion-swim-one @ 78f6c796c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_valley_mounts: everything green but PERF, a timing:** ridden 122 us (100 allowed) with two jobs beside. It has been between 101 and 188 us under load on other branches, the playtest's among them, and passed on some; a number, no verdict.

**test_out_of_the_water on 78f6c796: two rows red, both in plate (45 kg)**, the rest green:

- **OW6, as on d5905cf0:** 1 place, none allowed: from (-65.4, 16.4) toward (-73.6, 11.6) he stands dry on a low ledge 0.35 m over the water at (-75.25, -1.25, 10.38) and gets no further that way
- **OW4, not in the answer for d5905cf0:** of the 3 upright banks that hold him without hands or jump, one still holds him with them: way (0, 1) at (-66.9, 27.7) or way (0.38, 0.92) at (-65.1, 27.6), both 0.60 m over the water, held after 3.0 and 4.8 s with one leap each; the first is the spot the test itself knows by the goods on the landing's edge

The suite is green on nature's join 48a763c1 and on the slopes 486f8fb4, neither of which has this branch. **The second run has both rows red again, at the same spots to the centimetre, so neither is chance or load.** **test_n_water_e2e is green now; its SADDLE row was red on d5905cf0.** open_shoulder, horse_river and valley_saddle are green too.

4 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_horse_river, test_n_water_e2e, test_open_shoulder, test_out_of_the_water, test_out_of_the_water.run2, test_valley_mounts, test_valley_saddle

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_river | PASS | 124 | 3.1 | 2 |
| test_n_water_e2e | PASS | 373 | 3.3 | 2 |
| test_open_shoulder | PASS | 103 | 3.0 | 2 |
| test_out_of_the_water | **red** | 1467 | 3.2 | 1 |
| test_out_of_the_water.run2 | **red** | 1355 | 3.1 | 2 |
| test_valley_mounts | **red** | 262 | 3.4 | 2 |
| test_valley_saddle | PASS | 338 | 3.3 | 2 |

test_out_of_the_water:
```
  [FAIL] OW4 :: the same 3 with them, 45 kg: 1 hold him, he goes up 2
  [FAIL] OW6 :: in plate at 1, 0 at most
OUT OF THE WATER: 2 FAILED
```

test_out_of_the_water.run2:
```
  [FAIL] OW4 :: the same 3 with them, 45 kg: 1 hold him, he goes up 2
  [FAIL] OW6 :: in plate at 1, 0 at most
OUT OF THE WATER: 2 FAILED
```

test_valley_mounts:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 122.3 us, idle 6.8 us, live average 190.0 us
```


## The rows of the session before (23 December)

_As the session before left it: part, 6 to come, 19:37 UTC, by GT3_
- branch: claude/prod-motion-swim-one @ 78f6c796c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**So far on 78f6c796: 28 of 29 suites green. test_line_climb is mended (LC3 0.092 m, 0.10 allowed), and swim_pose, climb_out, leap_out, ledge, hero_way and dodge_feet are green.**

**test_at_ease 1219 of 1220, the known row:** `small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)`, as on f68ea6ab, which is in this branch. 6ad0a66d mends it, but brings another (robe, putting away, 14.7): RES_1223_185257_motion-shoulder.md.

The valley suites follow behind nature's (lead, 14:01 ET) and the playtest rows.

32 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_arm_clear | PASS | 24 | 0.3 | 3 |
| test_arms_worn | PASS | 4 | 0.3 | 3 |
| test_at_ease | **red** | 230 | 2.0 | 3 |
| test_bow_draw_pose | PASS | 4 | 0.3 | 3 |
| test_camera_lock_mouse | PASS | 4 | 0.3 | 3 |
| test_climb_out | PASS | 221 | 0.3 | 3 |
| test_defeat_order | PASS | 2 | 0 | 3 |
| test_dodge_feet | PASS | 33 | 0.3 | 3 |
| test_every_script_loads | PASS | 111 | 2.2 | 3 |
| test_figures | PASS | 5 | 0.3 | 3 |
| test_hand_grip | PASS | 28 | 0.3 | 3 |
| test_hero_framing | PASS | 2 | 0 | 3 |
| test_hero_way | PASS | 91 | 0.3 | 3 |
| test_horse_ride | PASS | 30 | 2.2 | 3 |
| test_input_and_prefs_wiring | PASS | 32 | 2.2 | 3 |
| test_leap_out | PASS | 102 | 0.3 | 3 |
| test_ledge | PASS | 49 | 0.3 | 3 |
| test_line_climb | PASS | 51 | 0.3 | 3 |
| test_overhaul_p5_locomotion | PASS | 24 | 0.3 | 3 |
| test_player_screens | PASS | 32 | 2.0 | 3 |
| test_relaxed_no_cost | PASS | 11 | 0.3 | 3 |
| test_ride_pose | PASS | 8 | 0.3 | 3 |
| test_rig | PASS | 129 | 0.3 | 3 |
| test_rock_climb | PASS | 95 | 0.3 | 3 |
| test_saddle_fight | PASS | 44 | 0.3 | 3 |
| test_shoulder_attach | PASS | 15 | 0.3 | 3 |
| test_shove_jump | PASS | 12 | 0.3 | 3 |
| test_skirts | PASS | 83 | 0.3 | 3 |
| test_swim_pose | PASS | 94 | 0.3 | 3 |
| test_swing_contact | PASS | 106 | 0.3 | 3 |
| test_viewmodel_coverage | PASS | 13 | 0.3 | 3 |
| test_weapon_fit | PASS | 27 | 0.3 | 3 |
| test_windup_pose_face | PASS | 21 | 0.3 | 3 |

test_at_ease:
```
  [FAIL] small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
```

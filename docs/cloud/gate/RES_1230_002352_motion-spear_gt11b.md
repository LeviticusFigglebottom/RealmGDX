# Result 1230_002352_motion-spear_gt11b (whole, 03:02 UTC, by GT11's second session)
- branch: claude/prod-motion-r29 @ dfa70f57f7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **13 pass, 7 not**; SCRIPT ERROR lines, all runs: 0

taken whole, together with the suites of 1229_231236_motion-turn (ad667c3d) and 1229_232547_motion-bow (0b5e16df): both commits are in this one, so every suite runs once, here. test_spear_stands runs also on 30f0248b, the branch's next commit, which says it lifts the butt.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_anim_events | dfa70f57f7 | pass | 40 | 3.1 | 0 | 0 | 2 |
| test_cover | dfa70f57f7 | pass | 91 | 3.3 | 0 | 0 | 2 |
| test_at_ease | dfa70f57f7 | RED | 172 | 3.2 | 0 | 0 | 2 |
| test_at_ease (run 2, alone) | dfa70f57f7 | RED | 159 | 3.2 | 0 | 0 | 0 |
| test_person_foe | dfa70f57f7 | pass | 50 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | dfa70f57f7 | pass | 100 | 3.2 | 0 | 0 | 2 |
| test_bow_draw_pose | dfa70f57f7 | RED | 33 | 3.1 | 0 | 0 | 2 |
| test_bow_draw_pose (run 2, alone) | dfa70f57f7 | RED | 31 | 3.1 | 0 | 0 | 0 |
| test_spear_stands | dfa70f57f7 | RED | 35 | 3.3 | 0 | 0 | 2 |
| test_spear_stands (run 2, alone) | dfa70f57f7 | RED | 33 | 3.2 | 0 | 0 | 0 |
| test_soles | dfa70f57f7 | pass | 36 | 3.1 | 0 | 0 | 2 |
| test_view_heave | dfa70f57f7 | pass | 33 | 3.1 | 0 | 0 | 2 |
| test_turns_end_where | dfa70f57f7 | pass | 45 | 3.2 | 0 | 0 | 2 |
| test_viewmodel_coverage | dfa70f57f7 | pass | 39 | 3.3 | 0 | 0 | 2 |
| test_turns_round | dfa70f57f7 | pass | 32 | 3.2 | 0 | 0 | 2 |
| test_take_seat_e2e | dfa70f57f7 | pass | 123 | 4.6 | 0 | 2 | 2 |
| test_tpose_detector | dfa70f57f7 | pass | 98 | 4.6 | 0 | 0 | 1 |
| test_stairs_walked | dfa70f57f7 | pass | 291 | 6.5 | 0 | 0 | 1 |
| test_spear_stands~on30f0248b | 30f0248b02 | RED | 36 | 3.2 | 0 | 0 | 1 |
| test_walk_smooth | dfa70f57f7 | killed (memory?) | 472 | 7.7 | 0 | 0 | 1 |
| test_walk_smooth~crowds30 | dfa70f57f7 | RED | 71 | 6.4 | 0 | 0 | 0 |
| test_walk_smooth~hamlet-roads | dfa70f57f7 | pass | 512 | 9.5 | 0 | 0 | 0 |
| test_walk_smooth~crowds30-on6cde8006 | 6cde800646 | RED | 77 | 6.3 | 0 | 0 | 2 |

### test_at_ease, run 1: RED (exit 1)
```
[FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
[FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
--- last lines
  [PASS] long skirt, unarmed: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands -- before the belt 69 percent of a minute, 1.0 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
test_at_ease: 1218 of 1220
```

### test_at_ease, run 2: RED (exit 1)
```
[FAIL] small: ride arms_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (arming_sword heater_shield; hips, -20 cm under the seat's middle)
[FAIL] small: ride stow_hip touches him -- off him 6.0 cm (rondel_dagger tower_shield), into him 0.0 cm (battle_axe kite_shield; upper_leg_l, 3 cm under the seat's middle)
--- last lines
  [PASS] long skirt, unarmed: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands -- before the belt 69 percent of a minute, 1.0 cm in a tick at most
  [PASS] long skirt, arming_sword: her hands (planted: as if her legs were seen) -- before the belt 0 percent of a minute, 0.1 cm in a tick at most
test_at_ease: 1218 of 1220
```

### test_bow_draw_pose, run 1: RED (exit 2)
```
x held at full draw his bow hand moves 9.7 mm to and fro
x planted fault: one who never tires shakes 19.9 mm
--- last lines
    x held at full draw his bow hand moves 9.7 mm to and fro
    ok out of wind it shakes 27.6 mm
    x planted fault: one who never tires shakes 19.9 mm
BOW DRAW POSE: 14 checks, 2 failed
```

### test_bow_draw_pose, run 2: RED (exit 2)
```
x held at full draw his bow hand moves 9.7 mm to and fro
x planted fault: one who never tires shakes 19.9 mm
--- last lines
    x held at full draw his bow hand moves 9.7 mm to and fro
    ok out of wind it shakes 27.6 mm
    x planted fault: one who never tires shakes 19.9 mm
BOW DRAW POSE: 14 checks, 2 failed
```

### test_spear_stands, run 1: RED (exit 1)
```
FAIL SP1 guard m "" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "guard" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "guard" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "guard_talk" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "guard_talk" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "patrol" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "patrol" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "idle_look" standing and turning: 4 degrees off upright at most, the butt -14 to 0 cm over the ground
FAIL SP1 guard m "idle_look" walking: 2 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "guard" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "guard" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "guard_talk" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "guard_talk" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "patrol" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "patrol" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "idle_look" standing and turning: 4 degrees off upright at most, the butt -17 to 0 cm over the ground
FAIL SP1 guard f "idle_look" walking: 2 degrees off upright at most, the butt -20 to 0 cm over the ground
FAIL SP1 commoner m "" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "guard" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "guard" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "guard_talk" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "guard_talk" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "patrol" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "patrol" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "idle_look" standing and turning: 2 degrees off upright at most, the butt -8 to 0 cm over the ground
FAIL SP1 commoner m "idle_look" walking: 2 degrees off upright at most, the butt -11 to 0 cm over the ground
FAIL SP3 the hero at his ease, lucerne_warhammer (heavy_2h): 61 degrees off upright at most, a neighbour 0.59 m from an end
FAIL SP3 the hero at his ease, great_dane_axe (heavy_2h): 60 degrees off upright at most, a neighbour 0.57 m from an end
SPEAR STANDS: 32 FAILED
--- last lines
ok   SP3 the hero at his ease, halberd (polearm): 2 degrees off upright at most, a neighbour 0.76 m from an end
FAIL SP3 the hero at his ease, lucerne_warhammer (heavy_2h): 61 degrees off upright at most, a neighbour 0.59 m from an end
FAIL SP3 the hero at his ease, great_dane_axe (heavy_2h): 60 degrees off upright at most, a neighbour 0.57 m from an end
SPEAR STANDS: 32 FAILED
```

### test_spear_stands, run 2: RED (exit 1)
```
FAIL SP1 guard m "" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "guard" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "guard" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "guard_talk" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "guard_talk" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "patrol" standing and turning: 4 degrees off upright at most, the butt -12 to 0 cm over the ground
FAIL SP1 guard m "patrol" walking: 2 degrees off upright at most, the butt -15 to 0 cm over the ground
FAIL SP1 guard m "idle_look" standing and turning: 4 degrees off upright at most, the butt -14 to 0 cm over the ground
FAIL SP1 guard m "idle_look" walking: 2 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "guard" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "guard" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "guard_talk" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "guard_talk" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "patrol" standing and turning: 4 degrees off upright at most, the butt -16 to 0 cm over the ground
FAIL SP1 guard f "patrol" walking: 2 degrees off upright at most, the butt -19 to 0 cm over the ground
FAIL SP1 guard f "idle_look" standing and turning: 4 degrees off upright at most, the butt -17 to 0 cm over the ground
FAIL SP1 guard f "idle_look" walking: 2 degrees off upright at most, the butt -20 to 0 cm over the ground
FAIL SP1 commoner m "" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "guard" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "guard" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "guard_talk" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "guard_talk" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "patrol" standing and turning: 3 degrees off upright at most, the butt -7 to 0 cm over the ground
FAIL SP1 commoner m "patrol" walking: 2 degrees off upright at most, the butt -10 to 0 cm over the ground
FAIL SP1 commoner m "idle_look" standing and turning: 2 degrees off upright at most, the butt -8 to 0 cm over the ground
FAIL SP1 commoner m "idle_look" walking: 2 degrees off upright at most, the butt -11 to 0 cm over the ground
FAIL SP3 the hero at his ease, lucerne_warhammer (heavy_2h): 61 degrees off upright at most, a neighbour 0.59 m from an end
FAIL SP3 the hero at his ease, great_dane_axe (heavy_2h): 60 degrees off upright at most, a neighbour 0.57 m from an end
SPEAR STANDS: 32 FAILED
--- last lines
ok   SP3 the hero at his ease, halberd (polearm): 2 degrees off upright at most, a neighbour 0.76 m from an end
FAIL SP3 the hero at his ease, lucerne_warhammer (heavy_2h): 61 degrees off upright at most, a neighbour 0.59 m from an end
FAIL SP3 the hero at his ease, great_dane_axe (heavy_2h): 60 degrees off upright at most, a neighbour 0.57 m from an end
SPEAR STANDS: 32 FAILED
```

### test_spear_stands~on30f0248b, run 1: RED (exit 1)
```
FAIL SP3 the hero at his ease, lucerne_warhammer (heavy_2h): 61 degrees off upright at most, a neighbour 0.59 m from an end
FAIL SP3 the hero at his ease, great_dane_axe (heavy_2h): 60 degrees off upright at most, a neighbour 0.57 m from an end
SPEAR STANDS: 2 FAILED
--- last lines
ok   SP3 the hero at his ease, halberd (polearm): 2 degrees off upright at most, a neighbour 0.76 m from an end
FAIL SP3 the hero at his ease, lucerne_warhammer (heavy_2h): 61 degrees off upright at most, a neighbour 0.59 m from an end
FAIL SP3 the hero at his ease, great_dane_axe (heavy_2h): 60 degrees off upright at most, a neighbour 0.57 m from an end
SPEAR STANDS: 2 FAILED
```

### test_walk_smooth, run 1: killed (memory?) (exit -9)
```
[FAIL] crowds@30 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.36 of the body's speed, 0 frames a foot jumps
[FAIL] hamlet@30 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
--- last lines
 -- hamlet at 30 fps (30 s)
  [FAIL] hamlet@30 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed
```

### test_walk_smooth~crowds30, run 1: RED (exit 1)
```
[FAIL] crowds@30 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.36 of the body's speed, 0 frames a foot jumps
--- last lines
  [PASS] crowds@30 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.16 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    NOTE crowds at 30 fps done, engine physics 60/s, the tree's own interpolation off
== test_walk_smooth: 51 passed, 1 failed ==
```

### test_walk_smooth~crowds30-on6cde8006, run 1: RED (exit 1)
```
[FAIL] crowds@30 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.35 of the body's speed, 0 frames a foot jumps
--- last lines
  [PASS] crowds@30 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.14 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    NOTE crowds at 30 fps done, engine physics 60/s, the tree's own interpolation off
== test_walk_smooth: 51 passed, 1 failed ==
```

**What it comes to**
- test_spear_stands: 32 rows red on dfa70f57 (30 of them SP1, the butt in the ground); on 30f0248b, the next commit, those 30 are green and two stay red: SP3, the hero at his ease with the lucerne_warhammer and the great_dane_axe (heavy_2h) holds it 61 and 60 degrees off upright.
- test_bow_draw_pose: the same two rows red, with the same numbers, beside others and alone: held at full draw the hand moves 9.7 mm (under 8 wanted), and the planted archer who never tires shakes 19.9 mm. Both rows are new with 0b5e16df.
- test_at_ease: the two rows of the small body in the saddle are the ones GT3's handoff of 29 December names as the test's own; nothing new is red there.
- test_walk_smooth: run 1 is no verdict (memory ran out through an import of mine, and I stopped it). In parts: crowds, actor and horse ran whole in run 1, hamlet and roads by themselves; all green but one row, crowds@30 "settlement at a gallop 0-6 m feet" (0.36). It is red alone as well, and on 6cde8006 (row crowds30-on6cde8006), the join of 29 December: not from this branch's new commits.

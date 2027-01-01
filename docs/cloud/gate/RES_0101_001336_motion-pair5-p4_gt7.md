# RES 0101_001336_motion-pair5-p4_gt7
- **in work, 7 to go**, GT7, 2027-01-01 00:24 UTC. claude/prod-motion-trial-p4 001f0c4b2. **Taken by GT7, 00:17 UTC: test_roll_held, test_roll_key, test_roll_cloak, test_dodge_feet, test_hud_layout, test_every_script_loads, test_n_fights_e2e.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Lines asked for

`test_roll_key`, every line:
```
region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
--- text 1.75 on (914, 514)
  PASS: the game took text size 1.75 (HUD orchestrator, HUD, hub: [1.75, 1.75, 1.75])
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (6 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (6 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 26 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (7 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (7 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 13 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 9 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rolls (res://tests/ui/test_roll_key.gd:116)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 standing: { "press": 1, "ms": 317, "frames": 3, "fit": true, "rolled": true }
  PASS: RL3 standing: a tap over a hitch of 250 ms rolls { "press": 1, "ms": 317, "frames": 3, "fit": true, "rolled": true }
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:118)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:160)
       [3] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rolls (res://tests/ui/test_roll_key.gd:116)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 walking: { "press": 1, "ms": 335, "frames": 4, "fit": false, "rolled": true }
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:158)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 walking: { "press": 2, "ms": 312, "frames": 4, "fit": true, "rolled": true }
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls { "press": 2, "ms": 312, "frames": 4, "fit": true, "rolled": true }
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:118)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:160)
       [3] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rolls (res://tests/ui/test_roll_key.gd:121)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 planted: { "press": 1, "ms": 310, "frames": 4, "fit": true, "rolled": false }
  PASS: RL3 planted, the press measured to the frame that reads its end: the same tap is a run { "press": 1, "ms": 310, "frames": 4, "fit": true, "rolled": false }
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:125)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:126)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL3 held for 0.4 s with that hitch in it: a run, no roll (13 frames)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:128)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:132)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:134)
       [3] _rolled (res://tests/ui/test_roll_key.gd:62)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:136)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:138)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=15 failed=0 cut=0
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_roll_held | 001f0c4b2 | pass | 84 | 3.4 | 0 |
| test_roll_key | 001f0c4b2 | pass | 131 | 4.6 | 0 |

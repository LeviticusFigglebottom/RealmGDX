# Result 0101_081921_weapons-deep-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p4 @ 18945d44; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_deep_plant, test_gear_on_back, table_gear_on_back, 08:21 UTC. **What is not named here is free.**

**probe_deep_plant on 18945d44: GB6 sees the fault, as it should.** With the long arms hung as before (12 degrees) it is red for the halberd at a run and at a sprint and for the spear with heater at a sprint, each "6.0 cm under his skin". The spear at a RUN is not red by GB6.
Beside it two rows of GB1 say "**inf** cm off at the nearest" for the halberd (known 6.4 and 6.2): with the planted slant the rule finds nothing of him near it at all at some tick, so the number is no measure. And GB2, the heater over the spear at a run: 12.8 cm, less than the 24.6 known.

**table_gear_on_back on 18945d44: 1456 checks, 82 red: 22 known, 60 new (73c505dc had 251 new ones of GB6). 52 of the 60 are shields and a bow on his back, by GB6:**

| how many | rule | what |
|---|---|---|
| 29 | GB6 | heater_shield on his back, 6 to 8 cm, in most states |
| 13 | GB6 | buckler on his back, 6 to 10 cm, in every state, standing too |
| 8 | GB6 | kite_shield under a cloak (run, walk, halt, swim), 6 to 8 cm |
| 2 | GB6 | recurve_bow under a cloak (run 8, swim 6) |
| 4 | GB6 | at a swim or a sneak, 6 cm: arming_sword (buckler swim, heater_short sneak), battle_axe (hatchet swim), bastard_longsword (plate and cloak, swim; green when he is asked for the swim alone) |
| 3 | GB2 | dane_and_heater sit, spear_heater sit and swim: "inf" |
| 1 | GB1 | heater_cloak walk, arming_sword 6.8 cm |

**test_gear_on_back (the short one) is red by the same: 5 rows, 4 of them the heater.**
**Where the heater is in him (a copy that says the point): in the trunk, 6 cm from the skin of his back and about 20 cm from that of his front.** No limb is concerned, so the new rule does what it is for.
**What it is, for the heater and the buckler: the grip, in the three states asked.** The deepest point lies, at every tick looked at, in the middle of the board at the very innermost of it: heater (0.05, 0.06 to 0.08, -0.03) of a mesh that goes from z -0.03 to 0.14; buckler (0.01, 0.05, -0.01), from -0.02: the grip and straps in the board's hollow. voxel_rig.gd:2241 lets them give way into him on purpose ("they stood it a hand off"), and `_thing` in the test counts all of the mesh. That was asked for the crouch, the walk and the seat; if the other states are the same thing (not asked; the buckler's 10 cm at a gallop may be more), 42 of the 60 rows are the test's: measure the board without what stands in its hollow.
**The kite under a cloak is another thing:** its point is at the lower edge, left (-0.26, -0.28, 0.06), walking, 6 cm behind the skin at his back with the left lower leg 8 cm under it and 12 cm behind: the board's edge, when the leg swings back. Not looked at in a picture.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_deep_plant [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 36 | 3.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 54 | 3.6 | 0 |
| table_gear_on_back [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 201 | 3.6 | 0 |
| test_gt6_deep -- only=heater state=sit,gallop (where) [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 38 | 3.6 | 0 |
| test_gt6_deep -- only=longsword_plate_cloak state=swim (where) [--fixed-fps 60] | 18945d44 | pass | 38 | 3.6 | 0 |
| test_gt6_deep -- only=heater,buckler,kite_cloak state=crouch,walk,sit (which_point) [--fixed-fps 60] | 18945d44 | **FAIL** rc=1 | 46 | 3.6 | 0 |

**probe_deep_plant [--fixed-fps 60]** @ 18945d44 (rc=1, 36 s)
```
  [FAIL] NEW GB6 :: halberd, run, stow_back halberd: 6.0 cm under his skin (tick 20)
  [FAIL] GB1 :: halberd, run, stow_back halberd: inf cm off at the nearest (tick 135) (known: 6.4, before 6.4)
  [FAIL] NEW GB6 :: halberd, sprint, stow_back halberd: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: halberd, sprint, stow_back halberd: inf cm off at the nearest (tick 10) (known: 6.2, before 6.2)
  [FAIL] GB2 :: spear_heater, run, shield_back heater_shield: its middle 12.8 cm off (tick 140), socket (0.0, 0.0, -0.03) (known: 24.6, before 24.6)
  [FAIL] NEW GB6 :: spear_heater, sprint, stow_back ash_spear: 6.0 cm under his skin (tick 85)
GEAR ON BACK: 20 checks, 6 failed
```

probe_deep_plant [--fixed-fps 60] @ 18945d44, lines asked for:
```
  [FAIL] NEW GB6 :: halberd, run, stow_back halberd: 6.0 cm under his skin (tick 20)
  [FAIL] GB1 :: halberd, run, stow_back halberd: inf cm off at the nearest (tick 135) (known: 6.4, before 6.4)
  [FAIL] NEW GB6 :: halberd, sprint, stow_back halberd: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: halberd, sprint, stow_back halberd: inf cm off at the nearest (tick 10) (known: 6.2, before 6.2)
  [FAIL] GB2 :: spear_heater, run, shield_back heater_shield: its middle 12.8 cm off (tick 140), socket (0.0, 0.0, -0.03) (known: 24.6, before 24.6)
  [FAIL] NEW GB6 :: spear_heater, sprint, stow_back ash_spear: 6.0 cm under his skin (tick 85)
GEAR ON BACK: 20 checks, 6 failed
```

**test_gear_on_back [--fixed-fps 60]** @ 18945d44 (rc=1, 54 s)
```
  [FAIL] GB6 :: crossbow_and_heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] GB6 :: heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB6 :: heater, gallop, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 6.0 cm under his skin (tick 115)
GEAR ON BACK: 148 checks, 5 failed
```

**table_gear_on_back [--fixed-fps 60]** @ 18945d44 (rc=1, 201 s)
```
  [FAIL] NEW GB6 :: crossbow_and_heater, run, shield_back heater_shield: 6.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: crossbow_and_heater, sprint, shield_back heater_shield: 6.0 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: crossbow_and_heater, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: crossbow_and_heater, sneak, shield_back heater_shield: 8.0 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: crossbow_and_heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] NEW GB6 :: crossbow_and_heater, trot, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: 8.0 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, run, shield_back kite_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 46.0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, swim, shield_back kite_shield: 6.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB6 :: hatchet, swim, stow_hip battle_axe: 6.0 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: heater, run, shield_back heater_shield: 6.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: heater, sprint, shield_back heater_shield: 6.0 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: heater, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: heater, sneak, shield_back heater_shield: 8.0 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] NEW GB6 :: heater, trot, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: heater, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: round, run, shield_back heater_shield: 6.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: round, sprint, shield_back heater_shield: 6.0 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: round, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: round, sneak, shield_back heater_shield: 8.0 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: round, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] NEW GB6 :: round, trot, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: round, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: kite_cloak, walk, shield_back kite_shield: 8.0 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: kite_cloak, run, shield_back kite_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 12.8)
  [FAIL] NEW GB6 :: kite_cloak, swim, shield_back kite_shield: 6.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: kite_cloak, halt, shield_back kite_shield: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] NEW GB6 :: heater_cloak, run, shield_back heater_shield: 8.0 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: heater_cloak, swim, shield_back heater_shield: 6.0 cm under his skin (tick 60)
  [FAIL] NEW GB6 :: heater_cloak, halt, shield_back heater_shield: 8.0 cm under his skin (tick 10)
  [FAIL] GB1 :: heater_cloak, trot, stow_hip arming_sword: 6.4 cm off at the nearest (tick 50) (known: 10.3, before 10.3)
  [FAIL] GB1 :: heater_cloak, gallop, stow_hip arming_sword: 6.3 cm off at the nearest (tick 95) (known: 10.0, before 10.0)
```

table_gear_on_back [--fixed-fps 60] @ 18945d44, lines asked for:
```
  [FAIL] NEW GB6 :: crossbow_and_heater, run, shield_back heater_shield: 6.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: crossbow_and_heater, sprint, shield_back heater_shield: 6.0 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: crossbow_and_heater, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: crossbow_and_heater, sneak, shield_back heater_shield: 8.0 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: crossbow_and_heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] NEW GB6 :: crossbow_and_heater, trot, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: crossbow_and_heater, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, walk, shield_back kite_shield: 8.0 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, run, shield_back kite_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 46.0)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, swim, shield_back kite_shield: 6.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: crossbow_and_kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB6 :: hatchet, swim, stow_hip battle_axe: 6.0 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: heater, run, shield_back heater_shield: 6.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: heater, sprint, shield_back heater_shield: 6.0 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: heater, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: heater, sneak, shield_back heater_shield: 8.0 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] NEW GB6 :: heater, trot, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: heater, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: round, run, shield_back heater_shield: 6.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: round, sprint, shield_back heater_shield: 6.0 cm under his skin (tick 85)
  [FAIL] NEW GB6 :: round, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 125)
  [FAIL] NEW GB6 :: round, sneak, shield_back heater_shield: 8.0 cm under his skin (tick 95)
  [FAIL] NEW GB6 :: round, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] NEW GB6 :: round, trot, shield_back heater_shield: 8.0 cm under his skin (tick 100)
  [FAIL] NEW GB6 :: round, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] NEW GB6 :: kite_cloak, walk, shield_back kite_shield: 8.0 cm under his skin (tick 15)
  [FAIL] NEW GB6 :: kite_cloak, run, shield_back kite_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.08, 0.04) (known: 12.8, before 12.8)
  [FAIL] NEW GB6 :: kite_cloak, swim, shield_back kite_shield: 6.0 cm under his skin (tick 110)
  [FAIL] NEW GB6 :: kite_cloak, halt, shield_back kite_shield: 6.0 cm under his skin (tick 5)
  [FAIL] GB1 :: kite_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 50) (known: 8.7, before 8.7)
  [FAIL] NEW GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125)
  [FAIL] NEW GB6 :: heater_cloak, run, shield_back heater_shield: 8.0 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: heater_cloak, swim, shield_back heater_shield: 6.0 cm under his skin (tick 60)
  [FAIL] NEW GB6 :: heater_cloak, halt, shield_back heater_shield: 8.0 cm under his skin (tick 10)
  [FAIL] GB1 :: heater_cloak, trot, stow_hip arming_sword: 6.4 cm off at the nearest (tick 50) (known: 10.3, before 10.3)
  [FAIL] GB1 :: heater_cloak, gallop, stow_hip arming_sword: 6.3 cm off at the nearest (tick 95) (known: 10.0, before 10.0)
  [FAIL] NEW GB6 :: heater_cloak, gallop, shield_back heater_shield: 6.0 cm under his skin (tick 325)
  [FAIL] NEW GB6 :: heater_short, crouch, shield_back heater_shield: 6.0 cm under his skin (tick 10)
  [FAIL] NEW GB6 :: heater_short, sneak, stow_hip arming_sword: 6.0 cm under his skin (tick 35)
  [FAIL] NEW GB6 :: heater_short, sit, shield_back heater_shield: 6.0 cm under his skin (tick 20)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] NEW GB6 :: heater_short, trot, shield_back heater_shield: 6.0 cm under his skin (tick 75)
  [FAIL] NEW GB6 :: heater_short, gallop, shield_back heater_shield: 8.0 cm under his skin (tick 105)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] NEW GB6 :: buckler, stand, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, walk, shield_back buckler: 6.0 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: buckler, run, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, sprint, shield_back buckler: 6.0 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: buckler, back, shield_back buckler: 6.0 cm under his skin (tick 5)
  [FAIL] NEW GB6 :: buckler, crouch, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, sneak, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, sit, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, fall, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, swim, stow_hip arming_sword: 6.0 cm under his skin (tick 45)
  [FAIL] NEW GB6 :: buckler, swim, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, halt, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] NEW GB6 :: buckler, trot, shield_back buckler: 8.0 cm under his skin (tick 105)
  [FAIL] NEW GB6 :: buckler, gallop, shield_back buckler: 10.0 cm under his skin (tick 140)
  [FAIL] NEW GB6 :: longsword_plate_cloak, swim, stow_back bastard_longsword: 6.0 cm under his skin (tick 115)
  [FAIL] NEW GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01)
  [FAIL] NEW GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03)
  [FAIL] NEW GB6 :: bow_cloak, run, stow_back recurve_bow: 8.0 cm under his skin (tick 80)
  [FAIL] NEW GB6 :: bow_cloak, swim, stow_back recurve_bow: 6.0 cm under his skin (tick 90)
  [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 13.1 cm off (tick 145), socket (0.0, 0.0, -0.01) (known: 15.9, before 15.9)
  [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 14.8 cm off (tick 110), socket (0.0, 0.0, 0.0) (known: 16.3, before 16.3)
  [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 18.9 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 21.0, before 21.0)
  [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 22.1 cm from his back (known: 24.4, before 24.4)
  [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 12.2 cm off (tick 55), socket (0.0, 0.0, 0.0) (known: 15.2, before 15.2)
  [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 15.1 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 16.7, before 16.7)
  [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 12.8 cm off (tick 90), socket (0.0, 0.04, 0.0) (known: 14.7, before 14.7)
  [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 12.9 cm off (tick 130), socket (0.0, 0.06, 0.0) (known: 14.6, before 14.6)
  [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 15.0 cm off (tick 35), socket (0.4, 0.15, 0.04) (known: 25.2, before 25.0)
  [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 12.0 cm off (tick 5), socket (0.0, 0.0, 0.0) (known: 14.6, before 14.6)
  [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 15.0 cm off (tick 30), socket (0.0, 0.0, 0.0) (known: 16.2, before 16.2)
  [FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 12.8 cm off (tick 0), socket (0.0, 0.0, 0.0) (known: 15.4, before 15.4)
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 12.0 cm off (tick 75), socket (0.0, 0.0, 0.0) (known: 14.7, before 14.7)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 12.1 cm off (tick 125), socket (0.0, 0.0, 0.0) (known: 15.1, before 15.1)
  [FAIL] NEW GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01)
GEAR ON BACK: 1456 checks, 82 failed
```

**test_gt6_deep -- only=heater state=sit,gallop (where) [--fixed-fps 60]** @ 18945d44 (rc=1, 38 s)
```
  [FAIL] GB6 :: heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB6 :: heater, gallop, shield_back heater_shield: 8.0 cm under his skin (tick 100)
GEAR ON BACK: 12 checks, 2 failed
```

test_gt6_deep -- only=heater state=sit,gallop (where) [--fixed-fps 60] @ 18945d44, lines asked for:
```
DEEP tick 20 shield_back 6 cm: at (0.06, 0.40, -0.36) between [left right up down front back] ["torso 22", "torso 10", "torso 22", "hips 14", "torso 6", "torso 18"] | hips y 0.16
DEEP tick 25 shield_back 6 cm: at (0.00, 0.42, -0.38) between [left right up down front back] ["torso 18", "torso 18", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.13
DEEP tick 30 shield_back 8 cm: at (0.04, 0.40, -0.38) between [left right up down front back] ["torso 22", "torso 14", "torso 16", "hips 20", "torso 8", "torso 18"] | hips y 0.10
DEEP tick 35 shield_back 6 cm: at (0.04, 0.44, -0.42) between [left right up down front back] ["torso 20", "torso 12", "torso 10", "torso 20", "torso 6", "torso 18"] | hips y 0.09
DEEP tick 40 shield_back 6 cm: at (0.04, 0.44, -0.42) between [left right up down front back] ["torso 20", "torso 12", "torso 10", "torso 22", "torso 6", "torso 18"] | hips y 0.09
DEEP tick 65 shield_back 6 cm: at (-0.04, 1.20, -0.02) between [left right up down front back] ["torso 10", "torso 18", "torso 12", "torso 6", "torso 6", "torso 18"] | hips y 1.08
DEEP tick 100 shield_back 8 cm: at (-0.06, 1.20, 0.00) between [left right up down front back] ["torso 10", "torso 22", "torso 14", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 1.08
DEEP tick 105 shield_back 6 cm: at (-0.08, 1.22, 0.08) between [left right up down front back] ["torso 6", "torso 22", "torso 8", "torso 6", "torso 6", "torso 20"] | hips y 1.09
DEEP tick 110 shield_back 6 cm: at (-0.08, 1.22, 0.08) between [left right up down front back] ["torso 6", "torso 22", "torso 8", "torso 6", "torso 6", "torso 20"] | hips y 1.09
DEEP tick 135 shield_back 6 cm: at (-0.06, 1.24, 0.02) between [left right up down front back] ["torso 8", "torso 20", "torso 10", "upper_leg_r 14", "torso 6", "torso 20"] | hips y 1.09
DEEP tick 140 shield_back 6 cm: at (-0.08, 1.22, 0.08) between [left right up down front back] ["torso 6", "torso 22", "torso 8", "upper_leg_r 10", "torso 6", "torso 20"] | hips y 1.09
DEEP tick 145 shield_back 6 cm: at (-0.08, 1.22, 0.08) between [left right up down front back] ["torso 6", "torso 22", "torso 8", "upper_leg_r 10", "torso 6", "torso 20"] | hips y 1.09
DEEP tick 200 shield_back 6 cm: at (-0.06, 1.22, 0.08) between [left right up down front back] ["torso 8", "torso 22", "torso 6", "torso 6", "torso 6", "torso 22"] | hips y 1.08
DEEP tick 205 shield_back 6 cm: at (-0.08, 1.22, 0.10) between [left right up down front back] ["torso 6", "torso 22", "torso 6", "torso 6", "torso 6", "torso 22"] | hips y 1.09
```

test_gt6_deep -- only=longsword_plate_cloak state=swim (where) [--fixed-fps 60] @ 18945d44, lines asked for:
```
DEEP tick 80 arms_back 6 cm: at (0.08, 1.06, -0.30) between [left right up down front back] ["torso 20", "torso 18", "torso 8", "hips 14", "torso 6", "torso 22"] | hips y 0.89
```

**test_gt6_deep -- only=heater,buckler,kite_cloak state=crouch,walk,sit (which_point) [--fixed-fps 60]** @ 18945d44 (rc=1, 46 s)
```
  [FAIL] GB6 :: heater, crouch, shield_back heater_shield: 8.0 cm under his skin (tick 20)
  [FAIL] GB6 :: heater, walk, shield_back heater_shield: 6.0 cm under his skin (tick 0)
  [FAIL] GB6 :: heater, sit, shield_back heater_shield: 8.0 cm under his skin (tick 30)
  [FAIL] GB6 :: kite_cloak, walk, shield_back kite_shield: 10.0 cm under his skin (tick 15)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 12.8 cm off (tick 20), socket (0.39, 0.07, 0.04)
  [FAIL] GB6 :: buckler, crouch, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] GB6 :: buckler, walk, shield_back buckler: 6.0 cm under his skin (tick 0)
  [FAIL] GB6 :: buckler, sit, shield_back buckler: 6.0 cm under his skin (tick 0)
GEAR ON BACK: 54 checks, 8 failed
```

test_gt6_deep -- only=heater,buckler,kite_cloak state=crouch,walk,sit (which_point) [--fixed-fps 60] @ 18945d44, lines asked for:
```
DEEP tick 20 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 22", "torso 16", "hips 16", "torso 8", "torso 16"] | hips y 0.39
DEEP tick 25 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 14", "hips 18", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 30 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 14", "hips 18", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 35 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 20", "torso 16", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.39
DEEP tick 40 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 10", "torso 18", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.39
DEEP tick 45 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 50 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 55 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 60 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 65 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 70 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.39
DEEP tick 75 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 10", "torso 16", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.39
DEEP tick 80 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 16", "torso 16", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.39
DEEP tick 85 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 22", "torso 16", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.39
DEEP tick 90 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 14", "upper_leg_r 12", "torso 6", "torso 18"] | hips y 0.38
DEEP tick 95 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 14", "upper_leg_r 14", "torso 6", "torso 18"] | hips y 0.38
DEEP tick 100 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 14", "upper_leg_r 14", "torso 6", "torso 18"] | hips y 0.38
DEEP tick 105 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "torso 16", "torso 8", "torso 6", "torso 6", "hips 10"] | hips y 0.38
DEEP tick 110 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 14", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.37
DEEP tick 115 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 10", "torso 14", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.37
DEEP tick 120 shield_back 8 cm: its own point (0.05, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 10", "hips 18", "torso 14", "upper_leg_r 10", "torso 8", "torso 16"] | hips y 0.37
DEEP tick 125 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 6", "torso 22", "torso 12", "upper_leg_r 14", "torso 6", "torso 18"] | hips y 0.36
DEEP tick 130 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 6", "torso 22", "torso 10", "upper_leg_r 14", "torso 6", "torso 18"] | hips y 0.36
DEEP tick 135 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 6", "torso 22", "torso 10", "hips 18", "torso 6", "torso 18"] | hips y 0.36
DEEP tick 140 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 6", "torso 22", "torso 10", "hips 18", "torso 6", "torso 18"] | hips y 0.36
DEEP tick 145 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 12", "upper_leg_r 12", "torso 6", "torso 16"] | hips y 0.35
DEEP tick 0 shield_back 6 cm: its own point (0.05, 0.08, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 8", "torso 22", "torso 16", "upper_leg_r 12", "torso 6", "torso 18"] | hips y 0.44
DEEP tick 20 shield_back 6 cm: its own point (0.02, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 22", "torso 10", "torso 22", "hips 14", "torso 6", "torso 18"] | hips y 0.16
DEEP tick 25 shield_back 6 cm: its own point (0.06, 0.0, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 18", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.13
DEEP tick 30 shield_back 8 cm: its own point (0.02, 0.04, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 22", "torso 14", "torso 16", "hips 20", "torso 8", "torso 18"] | hips y 0.10
DEEP tick 35 shield_back 6 cm: its own point (0.06, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 20", "torso 12", "torso 10", "torso 20", "torso 6", "torso 18"] | hips y 0.09
DEEP tick 40 shield_back 6 cm: its own point (0.06, 0.06, -0.03) of (-0.31, -0.49, -0.03)..(0.31, 0.35, 0.14), between [-x +x up down -z +z] ["torso 20", "torso 12", "torso 10", "torso 22", "torso 6", "torso 18"] | hips y 0.09
DEEP tick 15 shield_back 10 cm: its own point (-0.2, -0.22, 0.08) of (-0.37, -0.7, -0.03)..(0.37, 0.49, 0.19), between [-x +x up down -z +z] ["torso 22", "torso 18", "torso 12", "lower_leg_l 18", "torso 10", "upper_leg_l 18"] | hips y 0.81
DEEP tick 105 shield_back 6 cm: its own point (-0.26, -0.28, 0.06) of (-0.37, -0.7, -0.03)..(0.37, 0.49, 0.19), between [-x +x up down -z +z] ["torso 22", "torso 20", "torso 12", "lower_leg_l 8", "torso 6", "lower_leg_l 12"] | hips y 0.84
DEEP tick 125 shield_back 6 cm: its own point (-0.24, -0.29, 0.06) of (-0.37, -0.7, -0.03)..(0.37, 0.49, 0.19), between [-x +x up down -z +z] ["torso 18", "torso 22", "torso 10", "lower_leg_r 20", "torso 6", "upper_leg_r 14"] | hips y 0.84
DEEP tick 130 shield_back 6 cm: its own point (-0.23, -0.29, 0.07) of (-0.37, -0.7, -0.03)..(0.37, 0.49, 0.19), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 6", "lower_leg_r 6", "torso 8", "lower_leg_r 8"] | hips y 0.85
DEEP tick 0 shield_back 6 cm: its own point (0.01, 0.03, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 18", "torso 8", "torso 22", "hips 14", "torso 6", "torso 20"] | hips y 0.72
DEEP tick 5 shield_back 6 cm: its own point (0.01, 0.05, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 16", "torso 18", "hips 18", "torso 6", "torso 20"] | hips y 0.50
DEEP tick 10 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 18", "torso 18", "hips 20", "torso 6", "torso 18"] | hips y 0.43
DEEP tick 15 shield_back 6 cm: its own point (0.01, 0.02, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 12", "torso 18", "torso 14", "hips 14", "torso 6", "torso 20"] | hips y 0.40
DEEP tick 20 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 12", "torso 18", "torso 14", "hips 16", "torso 6", "torso 20"] | hips y 0.39
DEEP tick 25 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 18", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.39
DEEP tick 30 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 18", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.39
DEEP tick 35 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 18", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.39
DEEP tick 40 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 16", "hips 22", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 45 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 50 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 55 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 60 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 65 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 70 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 75 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 16", "hips 22", "torso 6", "torso 18"] | hips y 0.39
DEEP tick 80 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 16", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.39
DEEP tick 85 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 16", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.39
DEEP tick 90 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 16", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.38
DEEP tick 95 shield_back 6 cm: its own point (0.01, 0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 16", "torso 12", "hips 16", "torso 6", "torso 20"] | hips y 0.38
DEEP tick 100 shield_back 6 cm: its own point (0.01, -0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 16", "torso 14", "torso 12", "torso 6", "torso 18"] | hips y 0.38
DEEP tick 105 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 20", "torso 14", "hips 20", "torso 6", "torso 18"] | hips y 0.38
DEEP tick 110 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 14", "hips 20", "torso 6", "torso 18"] | hips y 0.37
DEEP tick 115 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 14", "hips 22", "torso 6", "torso 18"] | hips y 0.37
DEEP tick 120 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 14", "hips 20", "torso 6", "torso 18"] | hips y 0.37
DEEP tick 125 shield_back 6 cm: its own point (0.01, 0.02, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 16", "torso 12", "hips 14", "torso 6", "torso 20"] | hips y 0.36
DEEP tick 130 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 14", "hips 20", "torso 6", "torso 18"] | hips y 0.36
DEEP tick 135 shield_back 6 cm: its own point (0.01, 0.02, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 16", "torso 12", "hips 14", "torso 6", "torso 20"] | hips y 0.36
DEEP tick 140 shield_back 6 cm: its own point (0.01, -0.04, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 16", "torso 14", "torso 12", "torso 6", "torso 18"] | hips y 0.36
DEEP tick 145 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 20", "torso 10", "hips 20", "torso 6", "torso 18"] | hips y 0.35
DEEP tick 0 shield_back 6 cm: its own point (0.01, 0.05, -0.01) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 16", "torso 12", "hips 18", "torso 6", "torso 20"] | hips y 0.44
DEEP tick 5 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 18", "torso 16", "torso 18", "hips 18", "torso 6", "torso 18"] | hips y 0.69
DEEP tick 50 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 16", "torso 16", "torso 18", "hips 18", "torso 6", "torso 18"] | hips y 0.84
DEEP tick 55 shield_back 6 cm: its own point (-0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 20", "torso 16", "torso 16", "hips 20", "torso 6", "torso 18"] | hips y 0.83
DEEP tick 95 shield_back 6 cm: its own point (-0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 20", "torso 14", "torso 18", "hips 18", "torso 6", "torso 18"] | hips y 0.86
DEEP tick 0 shield_back 6 cm: its own point (0.01, 0.07, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 18", "torso 16", "torso 20", "hips 16", "torso 6", "torso 18"] | hips y 0.78
DEEP tick 15 shield_back 6 cm: its own point (0.02, 0.08, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 18", "torso 18", "hips 16", "torso 6", "torso 18"] | hips y 0.23
DEEP tick 30 shield_back 6 cm: its own point (0.02, 0.1, -0.02) of (-0.22, -0.22, -0.02)..(0.23, 0.22, 0.17), between [-x +x up down -z +z] ["torso 14", "torso 18", "torso 16", "hips 20", "torso 6", "torso 20"] | hips y 0.10
```

# Result 0101_061007_weapons-air2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p4 @ b610d2a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 1

taken by GT6: suites probe_board_air, table_gear_on_back, test_arms_worn, test_bow_on_his_back, test_ride_pose, 06:11 UTC. **What is not named here is free.**

**test_gear_on_back.gd does not compile since aebac25601, so nothing that stands on it can run (probe_board_air, table_gear_on_back, test_gear_on_back):** line 299 asks `FigureOps.BONES`; the list is in `RigParts` (rig/rig_parts.gd:23). Still so on the tip 65d6c248e0. **The rows "one_word_mended" are run with that one word changed in GT6's own tree, nothing else.**

**06:24 UTC, the air under the shield, old (e6c5e914) against new (b610d2a2), both measured here (way 0, cm):**

- **With a bow under it the shield comes nearer in all 16 rows, in none it goes farther:** standing, its middle from his back 17.4 to 14.0 (kite), 18.9 to 14.0 (heater); the air at its foot 48.6 to 31.4 and 44.1 to 31.7; with a cloak 35.7 to 11.6.
- **Without a bow nothing has changed, not one number: a plain shield on a man who stands still has 25.1 cm (kite) and 28.1 cm (heater) of air at its foot**, 6 to 8 cm at its middle. If the owner's picture is of a man without a bow, this commit does not touch it.
- The price: in all 16 the shield is deeper in what is beneath it, 2 to 4 cm standing or riding, 3 to 11 walking, and 15 to 24 cm more at a gallop under a cloak.

| stand | middle from his back, old | new | air at the foot, old | new | top, old | new |
|---|---|---|---|---|---|---|
| kite_shield | 8.2 | 8.2 | 25.1 | 25.1 | 3.8 | 3.8 |
| kite_shield +cloak | 7.5 | 7.5 | 5.0 | 4.9 | 10.0 | 10.0 |
| kite_shield +bow | 17.4 | 14.0 | 48.6 | 31.4 | 5.4 | 7.6 |
| kite_shield +bow +cloak | 18.1 | 13.6 | 35.7 | 11.6 | 13.4 | 11.2 |
| heater_shield | 6.1 | 6.1 | 28.1 | 28.1 | 6.5 | 6.5 |
| heater_shield +cloak | 5.4 | 5.4 | 11.7 | 11.7 | -1.2 | -1.2 |
| heater_shield +bow | 18.9 | 14.0 | 44.1 | 31.7 | 6.0 | 1.4 |
| heater_shield +bow +cloak | 18.5 | 11.7 | 22.1 | 13.7 | 4.5 | 0.7 |
| walk | middle from his back, old | new | air at the foot, old | new | top, old | new |
|---|---|---|---|---|---|---|
| kite_shield | 9.7 | 9.7 | 31.5 | 31.5 | 5.5 | 5.5 |
| kite_shield +cloak | 7.4 | 7.4 | 1.4 | 1.3 | 10.0 | 10.0 |
| kite_shield +bow | 18.2 | 16.4 | 49.9 | 41.1 | 5.5 | 7.7 |
| kite_shield +bow +cloak | 18.1 | 13.5 | 25.4 | 4.0 | 13.4 | 11.2 |
| heater_shield | 6.2 | 6.2 | 28.4 | 28.4 | 6.5 | 6.5 |
| heater_shield +cloak | 5.5 | 5.5 | 3.8 | 3.9 | -1.2 | -1.2 |
| heater_shield +bow | 20.2 | 16.2 | 45.1 | 42.3 | 6.6 | 4.8 |
| heater_shield +bow +cloak | 18.5 | 11.6 | 13.5 | 5.1 | 4.5 | 0.7 |
| halt | middle from his back, old | new | air at the foot, old | new | top, old | new |
|---|---|---|---|---|---|---|
| kite_shield | 8.2 | 8.2 | 19.8 | 19.8 | 3.4 | 3.4 |
| kite_shield +cloak | 7.5 | 7.5 | 5.2 | 5.3 | 10.0 | 10.0 |
| kite_shield +bow | 16.1 | 12.8 | 38.4 | 25.6 | 5.5 | 6.7 |
| kite_shield +bow +cloak | 18.1 | 13.6 | 35.9 | 22.4 | 13.4 | 11.2 |
| heater_shield | 6.0 | 6.0 | 26.9 | 26.9 | 6.4 | 6.4 |
| heater_shield +cloak | 5.4 | 5.4 | 12.3 | 12.3 | -1.2 | -1.2 |
| heater_shield +bow | 18.0 | 13.1 | 39.3 | 27.4 | 4.9 | 1.0 |
| heater_shield +bow +cloak | 18.5 | 11.7 | 22.6 | 14.2 | 4.5 | 0.7 |
| gallop | middle from his back, old | new | air at the foot, old | new | top, old | new |
|---|---|---|---|---|---|---|
| kite_shield | 8.2 | 8.2 | 19.9 | 19.9 | 3.4 | 3.4 |
| kite_shield +cloak | 7.5 | 7.5 | 14.7 | 14.7 | 10.0 | 10.0 |
| kite_shield +bow | 16.8 | 12.9 | 38.1 | 26.3 | 5.5 | 6.8 |
| kite_shield +bow +cloak | 18.4 | 13.6 | 39.7 | 21.5 | 13.4 | 11.2 |
| heater_shield | 6.0 | 6.0 | 27.7 | 27.7 | 6.4 | 6.4 |
| heater_shield +cloak | 5.6 | 5.6 | 20.9 | 21.0 | -1.2 | -1.2 |
| heater_shield +bow | 18.5 | 13.1 | 39.9 | 28.0 | 5.2 | 1.0 |
| heater_shield +bow +cloak | 18.7 | 11.7 | 32.6 | 18.2 | 4.6 | 0.7 |

test_arms_worn: green. **test_bow_on_his_back: 2 red, BB1 (the shortbow up to 4.7 degrees off the shot with a crossbow hung on him) and BB2 (6.2 degrees elsewhere, upper_arm_r, with the crossbow).** Both speak of a crossbow on his back, not of the bow this commit lays flat; not compared with the commit before.

table_gear_on_back (mended): killed once for memory; not run again, GT10 has the table on the newer d3ada151 (0101_061743_weapons-table4-p4).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| table_gear_on_back [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_arms_worn [--fixed-fps 60] | b610d2a2 | pass | 36 | 3.3 | 0 |
| test_bow_on_his_back [--fixed-fps 60] | b610d2a2 | **FAIL** rc=2 | 189 | 5.0 | 0 |
| test_ride_pose | b610d2a2 | pass | 40 | 3.5 | 0 |
| probe_board_air (one_word_mended) [--fixed-fps 60] | b610d2a2 | **FAIL** rc=1 | 82 | 3.6 | 0 |

**probe_board_air [--fixed-fps 60]** @ b610d2a2 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

**table_gear_on_back [--fixed-fps 60]** @ b610d2a2 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

table_gear_on_back [--fixed-fps 60] @ b610d2a2, lines asked for:
```
(none printed)
```

**test_bow_on_his_back [--fixed-fps 60]** @ b610d2a2 (rc=2, 189 s)
```
  [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him)
  [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow)
```

**probe_board_air (one_word_mended) [--fixed-fps 60]** @ b610d2a2 (rc=1, 82 s)
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 12.3
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 4.9 cm; its middle 7.5 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.3 cm; its middle 7.4 from his back; in what is beneath 12.6
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.3 cm; its middle 7.5 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 46.1
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 2.7
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 10.7
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 2.7
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 16.5 cm; its middle 2.9 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 2.8
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.7 cm; its middle 3.2 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.6 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 14.8
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 4.0 cm; its middle 13.5 from his back; in what is beneath 9.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 22.4 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.8, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 11.2, middle 2.6, foot 21.5 cm; its middle 13.6 from his back; in what is beneath 42.9
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 11.7 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 7.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.4 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 3.9
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 9.5
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 4.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 16.5 cm; its middle 2.9 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 4.1
```

probe_board_air (one_word_mended) [--fixed-fps 60] @ b610d2a2, lines asked for:
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 12.3
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 4.9 cm; its middle 7.5 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.3 cm; its middle 7.4 from his back; in what is beneath 12.6
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.3 cm; its middle 7.5 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 46.1
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 2.7
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 10.7
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 2.7
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 16.5 cm; its middle 2.9 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 2.8
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.7 cm; its middle 3.2 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.6 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 14.8
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 4.0 cm; its middle 13.5 from his back; in what is beneath 9.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 22.4 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.8, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 11.2, middle 2.6, foot 21.5 cm; its middle 13.6 from his back; in what is beneath 42.9
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 11.7 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 7.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.4 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 3.9
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 9.5
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 4.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 16.5 cm; its middle 2.9 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 4.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.7 cm; its middle 3.2 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.9 cm; its middle 11.7 from his back; in what is beneath 4.7
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 14.9
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.0, foot 4.9 cm; its middle 11.6 from his back; in what is beneath 4.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.3 cm; its middle 11.7 from his back; in what is beneath 4.7
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.8, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 38.4
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 11.7 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 7.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.3 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 21.0 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 3.9
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 9.5
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 4.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 16.5 cm; its middle 2.9 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 4.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.8 cm; its middle 3.2 from his back; in what is beneath 4.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.7 cm; its middle 11.7 from his back; in what is beneath 4.7
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.2 cm; its middle 3.2 from his back; in what is beneath 14.7
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.1, foot 5.1 cm; its middle 11.6 from his back; in what is beneath 4.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.1 cm; its middle 3.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.2 cm; its middle 11.7 from his back; in what is beneath 4.7
  [FAIL] AIR way 1, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.8, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 1, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 38.4
  [FAIL] AIR way 1, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 1, kite_shield +bow, walk, shield_back :: top 5.5, middle 8.0, foot 49.9 cm; its middle 18.2 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, halt, shield_back :: top 5.5, middle 7.5, foot 38.4 cm; its middle 16.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, gallop, shield_back :: top 5.5, middle 7.8, foot 38.1 cm; its middle 16.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.4 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 13.4, middle 7.2, foot 35.7 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.5 from his back; in what is beneath 6.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, walk, shield_back :: top 13.4, middle 7.2, foot 33.4 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.5 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, halt, shield_back :: top 13.4, middle 7.2, foot 36.0 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, gallop, arms_back :: top 13.3, middle 4.1, foot 16.4 cm; its middle 3.6 from his back; in what is beneath 40.5
  [FAIL] AIR way 1, kite_shield +bow +cloak, gallop, shield_back :: top 13.4, middle 7.8, foot 39.7 cm; its middle 18.4 from his back; in what is beneath 18.7
  [FAIL] AIR way 1, heater_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow, stand, shield_back :: top 6.0, middle 7.9, foot 44.1 cm; its middle 18.9 from his back; in what is beneath 1.8
  [FAIL] AIR way 1, heater_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 1, heater_shield +bow, walk, shield_back :: top 6.6, middle 8.4, foot 45.1 cm; its middle 20.2 from his back; in what is beneath 2.3
  [FAIL] AIR way 1, heater_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow, halt, shield_back :: top 4.9, middle 6.8, foot 39.3 cm; its middle 18.0 from his back; in what is beneath 2.3
  [FAIL] AIR way 1, heater_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow, gallop, shield_back :: top 5.2, middle 7.6, foot 39.9 cm; its middle 18.5 from his back; in what is beneath 2.3
  [FAIL] AIR way 1, heater_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 12.0 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, stand, shield_back :: top 4.5, middle 6.9, foot 22.4 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.5 from his back; in what is beneath 6.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, shield_back :: top 4.5, middle 6.9, foot 13.7 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.5 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, shield_back :: top 4.5, middle 6.9, foot 22.7 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, gallop, arms_back :: top 13.3, middle 4.1, foot 16.4 cm; its middle 3.6 from his back; in what is beneath 40.5
  [FAIL] AIR way 1, heater_shield +bow +cloak, gallop, shield_back :: top 4.6, middle 8.2, foot 32.6 cm; its middle 18.7 from his back; in what is beneath 23.1
  [FAIL] AIR way 1, heater_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow, stand, shield_back :: top 6.0, middle 7.9, foot 44.1 cm; its middle 18.9 from his back; in what is beneath 1.8
  [FAIL] AIR way 1, heater_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 1, heater_shield +bow, walk, shield_back :: top 6.6, middle 8.4, foot 45.1 cm; its middle 20.2 from his back; in what is beneath 2.3
  [FAIL] AIR way 1, heater_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow, halt, shield_back :: top 4.9, middle 6.8, foot 39.3 cm; its middle 18.0 from his back; in what is beneath 2.3
  [FAIL] AIR way 1, heater_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow, gallop, shield_back :: top 5.2, middle 7.6, foot 39.9 cm; its middle 18.5 from his back; in what is beneath 2.3
  [FAIL] AIR way 1, heater_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.3 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, stand, shield_back :: top 4.5, middle 6.9, foot 22.2 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.4 from his back; in what is beneath 6.1
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, shield_back :: top 4.5, middle 6.9, foot 13.5 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.2 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, shield_back :: top 4.5, middle 6.9, foot 22.6 cm; its middle 18.5 from his back; in what is beneath 2.2
```

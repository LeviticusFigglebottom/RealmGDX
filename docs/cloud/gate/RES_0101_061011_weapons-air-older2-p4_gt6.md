# Result 0101_061011_weapons-air-older2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-air-older2 @ e6c5e914; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_board_air, 06:12 UTC. **What is not named here is free.**

**test_gear_on_back.gd does not compile since aebac25601, so nothing that stands on it can run (probe_board_air, table_gear_on_back, test_gear_on_back):** line 299 asks `FigureOps.BONES`; the list is in `RigParts` (rig/rig_parts.gd:23). Still so on the tip 65d6c248e0. **The rows "one_word_mended" are run with that one word changed in GT6's own tree, nothing else.**
On the older tree two more names of the test do not exist (ArmsWorn.flat_crossbow, GearSeat.on_a_copy, both only for planted faults): taken out in GT6's tree for this run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air (one_word_mended) [--fixed-fps 60] | e6c5e914 | **FAIL** rc=1 | 68 | 3.6 | 0 |

**probe_board_air (one_word_mended) [--fixed-fps 60]** @ e6c5e914 (rc=1, 68 s)
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 12.3
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 5.0 cm; its middle 7.5 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.4 cm; its middle 7.4 from his back; in what is beneath 12.5
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.2 cm; its middle 7.5 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 45.8
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 5.5, middle 8.0, foot 49.9 cm; its middle 18.2 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 5.5, middle 7.5, foot 38.4 cm; its middle 16.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 5.5, middle 7.8, foot 38.1 cm; its middle 16.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.4 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.4, middle 7.2, foot 35.7 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.5 from his back; in what is beneath 6.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 13.4, middle 7.2, foot 25.4 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.5 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 13.4, middle 7.2, foot 35.9 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 13.3, middle 4.1, foot 16.4 cm; its middle 3.6 from his back; in what is beneath 40.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 13.4, middle 7.8, foot 39.7 cm; its middle 18.4 from his back; in what is beneath 18.7
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 12.2 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 4.1 cm; its middle 5.5 from his back; in what is beneath 6.9
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.5 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 6.0, middle 7.9, foot 44.1 cm; its middle 18.9 from his back; in what is beneath 1.8
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 6.6, middle 8.4, foot 45.1 cm; its middle 20.2 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 4.9, middle 6.8, foot 39.3 cm; its middle 18.0 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 5.2, middle 7.6, foot 39.9 cm; its middle 18.5 from his back; in what is beneath 2.3
```

probe_board_air (one_word_mended) [--fixed-fps 60] @ e6c5e914, lines asked for:
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 12.3
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 5.0 cm; its middle 7.5 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.4 cm; its middle 7.4 from his back; in what is beneath 12.5
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.2 cm; its middle 7.5 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 45.8
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 5.5, middle 8.0, foot 49.9 cm; its middle 18.2 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 5.5, middle 7.5, foot 38.4 cm; its middle 16.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 5.5, middle 7.8, foot 38.1 cm; its middle 16.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.4 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.4, middle 7.2, foot 35.7 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.5 from his back; in what is beneath 6.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 13.4, middle 7.2, foot 25.4 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.5 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 13.4, middle 7.2, foot 35.9 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 13.3, middle 4.1, foot 16.4 cm; its middle 3.6 from his back; in what is beneath 40.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 13.4, middle 7.8, foot 39.7 cm; its middle 18.4 from his back; in what is beneath 18.7
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 12.2 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 4.1 cm; its middle 5.5 from his back; in what is beneath 6.9
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.5 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 6.0, middle 7.9, foot 44.1 cm; its middle 18.9 from his back; in what is beneath 1.8
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 6.6, middle 8.4, foot 45.1 cm; its middle 20.2 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 4.9, middle 6.8, foot 39.3 cm; its middle 18.0 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 5.2, middle 7.6, foot 39.9 cm; its middle 18.5 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.2 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 4.5, middle 6.9, foot 22.3 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.1 cm; its middle 3.4 from his back; in what is beneath 6.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 4.5, middle 6.9, foot 13.5 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.2 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 4.5, middle 6.9, foot 22.7 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 13.3, middle 4.1, foot 16.4 cm; its middle 3.6 from his back; in what is beneath 40.5
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 4.6, middle 8.2, foot 32.6 cm; its middle 18.7 from his back; in what is beneath 23.1
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 11.7 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.8 cm; its middle 5.5 from his back; in what is beneath 7.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.3 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 6.0, middle 7.9, foot 44.1 cm; its middle 18.9 from his back; in what is beneath 1.8
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 6.6, middle 8.4, foot 45.1 cm; its middle 20.2 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 4.9, middle 6.8, foot 39.3 cm; its middle 18.0 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 5.2, middle 7.6, foot 39.9 cm; its middle 18.5 from his back; in what is beneath 2.3
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.3 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 4.5, middle 6.9, foot 22.1 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.1 cm; its middle 3.4 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 4.5, middle 6.9, foot 13.5 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.1 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 4.5, middle 6.9, foot 22.6 cm; its middle 18.5 from his back; in what is beneath 2.2
```

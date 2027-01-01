# Result 0101_061007_weapons-air2-p4_gt4 (FINAL)
- branch: claude/prod-weapons-p4; run on b610d2a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 1

**probe_board_air does not load, here as with GT3, GT8 and GT10, and the cause is not the probe: `game/rig/tests/test_gear_on_back.gd:299` says `FigureOps.BONES`, and FigureOps has no such list** ("Cannot find member BONES in base FigureOps", seen with --check-only on that file; the probe extends it and only says that it cannot resolve it). BONES is in RigParts; the cloak and skirt bones the loop looks for are all in `FigureOps.EXTRA`, so that is the word to put there. **The same line stands on the tip of claude/prod-weapons-p4 (65d6c248e0): every suite built on test_gear_on_back is down with it.** Both halves run here now with that one word changed in my copy; the lines follow.

**probe_board_air on b610d2a2, all its lines below.** Short, the shield on his back, standing (top / middle / foot, cm of air):
- kite 3.8 / 4.7 / 25.1; with a cloak 10.0 / 2.0 / 5.0; with a bow 7.6 / 2.7 / 31.4; with both 11.2 / 2.6 / 11.5
- heater 6.5 / 6.7 / 28.1; with a cloak -1.2 / 2.9 / 12.1; with a bow 1.4 / 3.6 / 31.7; with both 0.7 / 3.8 / 13.9
- **"way 1", the string off him, makes it worse at the foot:** kite and bow 48.6 (from 31.4), heater and bow 44.1 (from 31.7); what it cures is the depth in what lies beneath (kite and bow 2.7 to 0.0).
- **The round shield is not in the table:** the third block says `heater_shield` again with the heater's own numbers, so "round_shield" falls back to the heater somewhere on the way to his arm.

**The board's air, newer code (b610d2a2) against the older (e6c5e914), way 0, 48 rows in both:**
- **Without a bow the two are the same to a few millimetres** (kite, standing: foot 25.1 cm on both; heater 28.1 on both). So what stands off at the foot of a man who wears only the shield is old, and the new code has not touched it.
- **With a bow under it the newer code brings the shield nearer in every state:** kite and bow, standing, foot 48.6 to 31.4 cm, its middle 17.4 to 14.0 from his back; heater and bow 44.1 to 31.7, middle 18.9 to 14.0; with a cloak as well, kite 35.6 to 11.5, heater 22.3 to 13.9.
- **What it costs: the shield is deeper in what lies beneath** (kite and bow 0.0 to 2.7 cm standing, 10.7 walking; at the gallop with a cloak 18.7 to 42.9). "way 1" on the newer code is the older one's number again.

FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| probe_board_air | --fixed-fps 60 | RED (exit 1) | 3 | 0 | 1 | - | b610d2a2 |
| probe_board_air (line 299 mended in my copy) | --fixed-fps 60 | RED (exit 1) | 158 | 3.4 | 0 | - | b610d2a2 |

probe_board_air, the failing lines:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

probe_board_air, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

probe_board_air (line 299 mended in my copy), the failing lines:
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 12.3
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 5.0 cm; its middle 7.5 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.3 cm; its middle 7.4 from his back; in what is beneath 12.5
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
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.5 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.3 cm; its middle 3.2 from his back; in what is beneath 14.9
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 4.0 cm; its middle 13.5 from his back; in what is beneath 9.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 15.6 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.8, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 11.2, middle 2.6, foot 21.5 cm; its middle 13.6 from his back; in what is beneath 42.9
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 12.1 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 7.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.3 cm; its middle 5.4 from his back; in what is beneath 5.6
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

probe_board_air (line 299 mended in my copy), the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 5.3
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 12.3
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 5.0 cm; its middle 7.5 from his back; in what is beneath 5.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.3 cm; its middle 7.4 from his back; in what is beneath 12.5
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
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.5 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.3 cm; its middle 3.2 from his back; in what is beneath 14.9
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 4.0 cm; its middle 13.5 from his back; in what is beneath 9.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 5.2
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 15.6 cm; its middle 13.6 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.8, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 11.2, middle 2.6, foot 21.5 cm; its middle 13.6 from his back; in what is beneath 42.9
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 12.1 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 7.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.3 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 32.5
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 3.9
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.1
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 9.5
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 4.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 16.5 cm; its middle 2.9 from his back; in what is beneath 0.2
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 4.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.8 cm; its middle 3.2 from his back; in what is beneath 4.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.9 cm; its middle 11.7 from his back; in what is beneath 4.7
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 14.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.1, foot 5.0 cm; its middle 11.6 from his back; in what is beneath 4.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.0, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 5.5
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.3 cm; its middle 11.7 from his back; in what is beneath 4.7
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 3.0, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 38.4
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 7.1
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 8.3
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 6.2
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 16.2, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 6.3
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 3.0, foot 11.8 cm; its middle 5.4 from his back; in what is beneath 5.6
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 4.0 cm; its middle 5.5 from his back; in what is beneath 6.8
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.2, foot 12.5 cm; its middle 5.4 from his back; in what is beneath 5.6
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
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.3 cm; its middle 3.2 from his back; in what is beneath 14.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.1, foot 5.0 cm; its middle 11.6 from his back; in what is beneath 4.8
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.8, foot 4.1 cm; its middle 3.2 from his back; in what is beneath 5.1
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.5 cm; its middle 11.7 from his back; in what is beneath 4.7
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 1, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 3.1, foot 20.9 cm; its middle 3.6 from his back; in what is beneath 48.1
  [FAIL] AIR way 1, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.3 cm; its middle 11.7 from his back; in what is beneath 38.4
  [FAIL] AIR way 1, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.1
  [FAIL] AIR way 1, kite_shield +bow, walk, shield_back :: top 5.5, middle 8.0, foot 49.9 cm; its middle 18.2 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, halt, arms_back :: top 13.2, middle 6.8, foot 12.3 cm; its middle 2.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, halt, shield_back :: top 5.5, middle 7.5, foot 38.4 cm; its middle 16.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, gallop, arms_back :: top 13.2, middle 15.0, foot 20.3 cm; its middle 3.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow, gallop, shield_back :: top 5.5, middle 7.8, foot 38.1 cm; its middle 16.8 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.3 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 13.4, middle 7.2, foot 35.7 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.5 from his back; in what is beneath 6.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, walk, shield_back :: top 13.4, middle 7.2, foot 33.4 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.5 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, halt, shield_back :: top 13.4, middle 7.2, foot 36.4 cm; its middle 18.1 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, gallop, arms_back :: top 13.3, middle 4.1, foot 16.4 cm; its middle 3.6 from his back; in what is beneath 40.5
  [FAIL] AIR way 1, kite_shield +bow +cloak, gallop, shield_back :: top 13.4, middle 7.8, foot 39.8 cm; its middle 18.4 from his back; in what is beneath 18.7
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
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.4 from his back; in what is beneath 6.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, shield_back :: top 4.5, middle 6.9, foot 13.6 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.5 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, shield_back :: top 4.5, middle 6.9, foot 22.8 cm; its middle 18.5 from his back; in what is beneath 2.2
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
  [FAIL] AIR way 1, heater_shield +bow +cloak, stand, shield_back :: top 4.5, middle 6.9, foot 22.3 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.2, foot 7.3 cm; its middle 3.4 from his back; in what is beneath 6.1
  [FAIL] AIR way 1, heater_shield +bow +cloak, walk, shield_back :: top 4.5, middle 6.9, foot 13.5 cm; its middle 18.5 from his back; in what is beneath 2.2
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, arms_back :: top 13.3, middle 4.0, foot 12.1 cm; its middle 3.5 from his back; in what is beneath 0.0
  [FAIL] AIR way 1, heater_shield +bow +cloak, halt, shield_back :: top 4.5, middle 6.9, foot 22.5 cm; its middle 18.5 from his back; in what is beneath 2.2
GEAR ON BACK: 0 checks, 0 failed
```

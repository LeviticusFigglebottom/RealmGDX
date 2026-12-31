# Result 1231_214555_quests-dd_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-interface-trial5-p4 @ c5d2fdd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:47 UTC: test_evening_by_mouse, test_orientation_card_moves_on.** What is not named here is free.

**test_evening_by_mouse: the cause, and it can reach a player (small).** The card throws its plaques away and builds new ones when `KeyCap.glyph_stamp()` changes (road_choice_panel.gd, `_process`). `InputDeviceMode.set_mode` counts the FIRST event of a journey as a change of device, from "nothing yet" to "keys", though the prompts showed keys already. Here that first event is the mouse press itself: the plaque is freed between press and release, it says down, up and never pressed (printed in the probes below), and the click is lost. A player's hand moves the mouse six pixels first, which mostly hides it; from pad to mouse with a click and no movement it happens as well.
**Cure to try, core/input_device_mode.gd, set_mode (INTERFACE's file, nothing pushed by me):** remember `var shown := InputDeviceMode.mode(slot)` before setting (the parameter hides the plain name), and `return false` without raising `revision` when `shown` is the new mode already. The row "with the cure below" is the lane's own test with only that change. The window of 0 by 0 had nothing to do with it; its size cannot be set here at all.

**Proved: with that one change the evening goes on, 10 of 12** (before it, 0 of 1). It stops next at the bar's card: the row `flagon:room_take` is Choice11 at (901, 1007.5) and nothing lies under the pointer there. Most likely the row stands below the part of the card one can see and has to be scrolled to first, by the test or by a player with a mouse alone; I have not looked further.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | c5d2fdd6 | **FAIL** rc=1 | 136 | 5.0 | 0 |
| test_orientation_card_moves_on | c5d2fdd6 | pass | 150 | 5.0 | 0 |
| test_evening_by_mouse_told (GT9_probe) | c5d2fdd6 | **FAIL** rc=1 | 140 | 4.9 | 0 |
| test_evening_by_mouse_told (GT9_probe_sized) | c5d2fdd6 | **FAIL** rc=1 | 138 | 4.9 | 0 |
| test_evening_by_mouse (with_the_cure_below) | c5d2fdd6 | **FAIL** rc=1 | 235 | 5.4 | 0 |

**test_evening_by_mouse** @ c5d2fdd6 (rc=1, 136 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```

**test_evening_by_mouse_told (GT9_probe)** @ c5d2fdd6 (rc=1, 140 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```

test_evening_by_mouse_told (GT9_probe) @ c5d2fdd6, lines asked for:
```
PROBE before: vp /root size [P: (0.0, 0.0), S: (2.0, 2.0)] root (0, 0); b /root/RealmLauncher/WorldHost/LivingValley/ValleyOrientation/RoadChoiceLayer/RoadChoicePanel/Panel/@VBoxContainer@3268/Story/Told/Plaques/Plaque_told size (460.0, 56.0) xf [X: (1.0, 0.0), Y: (0.0, 1.0), O: (118.0, 571.0)] canvas [X: (1.0, 0.0), Y: (0.0, 1.0), O: (118.0, 571.0)]; disabled false filter 0 mode 1 vis true; card done false open_ms 105207 now 106252
PROBE after: heard ["InputEventMouseMotion", "InputEventMouseButton", "down", "up"]; hovered Plaque_told:<Button#4336876853686>; paused false; input off false; card RoadChoicePanel:<Control#4286041889368> done false; mouse 0
```

**test_evening_by_mouse_told (GT9_probe_sized)** @ c5d2fdd6 (rc=1, 138 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```

test_evening_by_mouse_told (GT9_probe_sized) @ c5d2fdd6, lines asked for:
```
PROBE before: vp /root size [P: (0.0, 0.0), S: (2.0, 2.0)] root (0, 0); b /root/RealmLauncher/WorldHost/LivingValley/ValleyOrientation/RoadChoiceLayer/RoadChoicePanel/Panel/@VBoxContainer@3301/Story/Told/Plaques/Plaque_told size (460.0, 56.0) xf [X: (1.0, 0.0), Y: (0.0, 1.0), O: (118.0, 571.0)] canvas [X: (1.0, 0.0), Y: (0.0, 1.0), O: (118.0, 571.0)]; disabled false filter 0 mode 1 vis true; card done false open_ms 102379 now 103270
PROBE sized: root (0, 0) rect [P: (0.0, 0.0), S: (2.0, 2.0)] mode 0
PROBE after: heard ["InputEventMouseMotion", "InputEventMouseButton", "down", "up"]; hovered Plaque_told:<Button#4289061788049>; paused false; input off false; card RoadChoicePanel:<Control#4225190926871> done false; mouse 0
PROBE valid false pressed false
```

**test_evening_by_mouse (with_the_cure_below)** @ c5d2fdd6 (rc=1, 235 s)
```
FAIL MOUSE the pointer is free and on Choice11 -- ["nothing", 0, (901.0, 1007.5)]
FAIL STOP the driver waits for: the row flagon:room_take -- ["", "dialogue,talk", "", (-20.32199, 3.070892, -22.34028), "aldric"]
```

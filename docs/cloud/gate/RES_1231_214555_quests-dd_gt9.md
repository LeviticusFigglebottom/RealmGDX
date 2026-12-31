# Result 1231_214555_quests-dd_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-interface-trial5-p4 @ c5d2fdd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:47 UTC: test_evening_by_mouse, test_orientation_card_moves_on.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | c5d2fdd6 | **FAIL** rc=1 | 136 | 5.0 | 0 |
| test_orientation_card_moves_on | c5d2fdd6 | pass | 150 | 5.0 | 0 |
| test_evening_by_mouse_told (GT9_probe) | c5d2fdd6 | **FAIL** rc=1 | 140 | 4.9 | 0 |
| test_evening_by_mouse_told (GT9_probe_sized) | c5d2fdd6 | **FAIL** rc=1 | 138 | 4.9 | 0 |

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

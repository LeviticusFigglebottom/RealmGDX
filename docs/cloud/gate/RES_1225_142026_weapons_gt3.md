# Result 1225_142026_weapons_gt3 (final, 14:40 UTC, by GT3)
- branch: claude/prod-weapons-probe @ b9ea7074f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Every line is marked [FAIL] so that it shows; "ok" and "BAD" are the verdicts.** BAD here: CF10 all six (the hem at rest hangs 22.4 to 29.0 cm behind his calf), and one CF8, the board, which tips by 10.5 degrees at most there (0.0 cm of cloth before it, 185730 places looked at). All other CF8 and CF9 lines are ok, trotting and running and going back too, which were BAD on 58eec4e2c.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_cloak_falls | **red** | 267 | 2.6 | 2 |

test_cloak_falls:
```
  [FAIL] at rest its hem stands off by 214 mm (plumb 195), for [(0.75326, 0.20622), (0.749347, 0.201192), (0.763723, 0.160721), (0.753033, 0.159884)]
  [FAIL] at rest its hem stands off by 235 mm (plumb 225), for [(0.735941, 0.22548), (0.732542, 0.219619), (0.750086, 0.180651), (0.7408, 0.177381)]
  [FAIL] at rest its hem stands off by 213 mm (plumb 187), for [(0.754788, 0.202424), (0.760771, 0.188736), (0.755076, 0.165126), (0.62084, 0.151904)]
  [FAIL] at rest its hem stands off by 230 mm (plumb 222), for [(0.739836, 0.221947), (0.7322, 0.21972), (0.736305, 0.181162), (0.757165, 0.173672)]
  [FAIL] at rest its hem stands off by 229 mm (plumb 204), for [(0.747875, 0.2113), (0.74964, 0.201251), (0.75408, 0.170507), (0.758903, 0.154852)]
  [FAIL] at rest its hem stands off by 219 mm (plumb 198), for [(0.74829, 0.210667), (0.750872, 0.199914), (0.753584, 0.170544), (0.76064, 0.152808)]
  [FAIL] at rest its hem stands off by 233 mm (plumb 223), for [(0.739416, 0.222458), (0.731462, 0.220483), (0.735423, 0.182179), (0.757151, 0.17394)]
  [FAIL] CF8 ok   shield on his back, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 45220 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (185943 places looked at); it tips by 10.5 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -8.6 cm before the middle of his hips, at (3.7, -3.8, -1.3)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.4 cm behind his calf
  [FAIL] at rest its hem stands off by 188 mm (plumb 74), for [(0.489311, 0.131592), (0.624118, 0.116756), (0.501955, 0.103634), (0.758924, 0.101996)]
  [FAIL] CF8 ok   shield on his back, trots: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 53284 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (186025 places looked at); it tips by 10.5 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -9.0 cm before the middle of his hips, at (-3.6, -3.5, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 26.8 cm behind his calf
  [FAIL] at rest its hem stands off by 153 mm (plumb 85), for [(0.505898, 0.131531), (0.487823, 0.123587), (0.640087, 0.113398), (0.621771, 0.098362)]
  [FAIL] CF8 ok   shield on his back, runs: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 87612 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 BAD  ... and the cloth is 0.0 cm before the board at most (185730 places looked at); it tips by 10.5 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -8.7 cm before the middle of his hips, at (3.4, -3.4, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 24.9 cm behind his calf
  [FAIL] CF8 ok   shield on his back, back: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 67917 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188314 places looked at); it tips by 10.4 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -4.0 cm before the middle of his hips, at (3.7, -4.0, -1.1)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.4 cm behind his calf
```

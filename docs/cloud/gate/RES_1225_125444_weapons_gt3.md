# Result 1225_125444_weapons_gt3 (final, 13:36 UTC, by GT3)
- branch: claude/prod-weapons-probe @ 58eec4e2c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The lane's probe: every line is marked [FAIL] so that it shows; "ok" and "BAD" are the verdicts.** BAD: CF8 trots (3.7 cm through, 7 of 90 looks), runs (6.9 cm, 1 of 90), back (0 corners met cloth, so nothing was measured); CF9 back (15.1 cm forward); CF10 all six (the hem at rest hangs 18.1 to 26.8 cm behind his calf). ok: the rest, the three planted ones too. (An older commit than the one in 1225_131055, which others have.)

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_cloak_falls | **red** | 264 | 2.6 | 1 |

test_cloak_falls:
```
  [FAIL] CF8 ok   shield on his back, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 48 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188051 places looked at); it tips by 10.1 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 7.2 cm before the middle of his hips, at (4.1, -5.4, 1.2)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.9 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, trots: a boot or calf 3.7 cm through the cloth at (-4.2, -10.4, -8.0), frame 189, in 7 of 90 looks; 1537 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (187956 places looked at); it tips by 10.2 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 6.8 cm before the middle of his hips, at (4.4, -4.8, 1.1)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 23.8 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, runs: a boot or calf 6.9 cm through the cloth at (-4.2, -10.4, -8.5), frame 15, in 1 of 90 looks; 35195 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188164 places looked at); it tips by 10.1 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 4.6 cm before the middle of his hips, at (4.0, -5.1, 0.7)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 19.1 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, back: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 0 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (189620 places looked at); it tips by 10.1 degrees at most
  [FAIL] CF9 BAD  ... no cloth further forward than 15.1 cm before the middle of his hips, at (3.6, -5.4, 2.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 26.8 cm behind his calf
  [FAIL] CF8 ok   shield on his back, left: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 47 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188660 places looked at); it tips by 10.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 10.2 cm before the middle of his hips, at (3.7, -5.5, 1.6)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 18.1 cm behind his calf
  [FAIL] CF8 ok   shield on his back, right: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 738 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188834 places looked at); it tips by 9.9 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 11.0 cm before the middle of his hips, at (4.1, -5.4, 1.8)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.7 cm behind his calf
  [FAIL] CF9 ok   planted, one stiff piece: 54.8 cm
```

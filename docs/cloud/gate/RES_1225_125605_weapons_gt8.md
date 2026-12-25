# Result 1225_125605_weapons_gt8 (final, 13:06 UTC, by GT8)
- branch: claude/prod-weapons-probe@43ad8a8d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **FAIL** | 1 | 268 | 0 | 0 |

**test_cloak_falls** (rc=1, 268 s)
```
  [FAIL] CF8 ok   shield on his back, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 44020 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188018 places looked at); it tips by 10.1 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 7.2 cm before the middle of his hips, at (4.1, -5.4, 1.2)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.8 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, trots: a boot or calf 4.1 cm through the cloth at (-4.1, -10.5, -8.0), frame 189, in 6 of 90 looks; 70986 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (187949 places looked at); it tips by 10.2 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 6.8 cm before the middle of his hips, at (4.4, -4.8, 1.1)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 23.8 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, runs: a boot or calf 6.8 cm through the cloth at (-4.2, -10.4, -8.5), frame 15, in 1 of 90 looks; 118987 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188083 places looked at); it tips by 10.1 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 4.6 cm before the middle of his hips, at (4.0, -5.2, 0.7)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 17.2 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, back: a boot or calf 7.0 cm through the cloth at (-3.6, -6.7, -3.1), frame 93, in 1 of 90 looks; 78747 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (189623 places looked at); it tips by 10.1 degrees at most
  [FAIL] CF9 BAD  ... no cloth further forward than 15.1 cm before the middle of his hips, at (3.6, -5.4, 2.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 26.2 cm behind his calf
  [FAIL] CF8 ok   shield on his back, left: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 43320 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188659 places looked at); it tips by 10.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 10.2 cm before the middle of his hips, at (3.7, -5.5, 1.6)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 18.1 cm behind his calf
  [FAIL] CF8 ok   shield on his back, right: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 43551 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (188798 places looked at); it tips by 9.9 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than 11.0 cm before the middle of his hips, at (4.1, -5.4, 1.8)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.4 cm behind his calf
  [FAIL] CF9 ok   planted, one stiff piece: 54.8 cm
  [FAIL] CF10 ok   planted, the hem held out: 26.8 cm
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 44.2 cm before it
```

**Taken by GT8, 12:58 UTC: test_cloak_falls.** What is not named here is not mine.


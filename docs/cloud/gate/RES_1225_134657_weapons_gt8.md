# Result 1225_134657_weapons_gt8 (final, 14:18 UTC, by GT8)
- branch: claude/prod-weapons-probe@fd823606; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **FAIL** | 1 | 231 | 0 | 0 |

**test_cloak_falls** (rc=1, 231 s)
```
  [FAIL] CF2 BAD  cloak, walk: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 200 and 322 mm out
  [FAIL] CF2 BAD  mail+cloak, walk: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 200 and 322 mm out
  [FAIL] CF8 ok   shield on his back, walks: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 38921 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (185663 places looked at); it tips by 10.4 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.3 cm before the middle of his hips, at (-3.4, -3.7, -1.2)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 26.2 cm behind his calf
  [FAIL] CF8 ok   shield on his back, trots: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 48918 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (185638 places looked at); it tips by 10.3 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.2 cm before the middle of his hips, at (3.7, -3.5, -1.2)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 27.4 cm behind his calf
  [FAIL] CF8 BAD  shield on his back, runs: a boot or calf 1.7 cm through the cloth at (-4.3, -10.1, -8.0), frame 15, in 1 of 90 looks; 130828 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (185846 places looked at); it tips by 10.5 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -5.9 cm before the middle of his hips, at (-3.5, -3.8, -1.2)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 22.7 cm behind his calf
  [FAIL] CF8 ok   shield on his back, back: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 73684 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (187322 places looked at); it tips by 10.3 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -1.2 cm before the middle of his hips, at (-3.3, -4.2, -1.2)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 28.4 cm behind his calf
  [FAIL] CF8 ok   shield on his back, left: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 39749 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (186561 places looked at); it tips by 10.0 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -5.4 cm before the middle of his hips, at (3.4, -3.9, -1.3)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 24.3 cm behind his calf
  [FAIL] CF8 ok   shield on his back, right: a boot or calf 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 40764 corners met cloth; the hem goes 43 mm in a frame at most
  [FAIL] CF8 ok   ... and the cloth is 0.0 cm before the board at most (186691 places looked at); it tips by 10.2 degrees at most
  [FAIL] CF9 ok   ... no cloth further forward than -6.1 cm before the middle of his hips, at (-3.3, -4.0, -1.4)
  [FAIL] CF10 BAD  ... and at rest its hem hangs 25.8 cm behind his calf
  [FAIL] CF9 ok   planted, one stiff piece: 58.5 cm
  [FAIL] CF10 ok   planted, the hem held out: 28.3 cm
  [FAIL] the board ends 0.69 down the cloak, which gives way by 109 mm there
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 46.7 cm before it
```

**Taken by GT8, 13:56 UTC: test_cloak_falls.** What is not named here is not mine.


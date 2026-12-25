# Result 1225_151602_weapons_gt5 (final, 15:35 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 15:17 UTC
- branch: claude/prod-weapons-probe @ 384134c3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **red** (exit 1) | 479 | 2.6 | 0 | 0 |

### test_cloak_falls: failing lines
```
  [FAIL] CF2 BAD  cloak, run: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 94 and 253 mm out
  [FAIL] CF2 BAD  mail+cloak, run: it turns back by more than 100 mm 1 times in 4.0 s; it hangs between 95 and 258 mm out
  [FAIL] CF7 ok   planted, it is where it has to be at once: [27, 70, 89] mm in a frame, still, walking, running
  [FAIL] at rest its hem stands off by 239 mm (plumb 229), for [(0.730364, 0.230406), (0.733464, 0.219017), (0.739468, 0.190809), (0.484732, 0.171465)]
  [FAIL] at rest its hem stands off by 228 mm (plumb 216), for [(0.740471, 0.220853), (0.735213, 0.216655), (0.740982, 0.176109), (0.755348, 0.174462)]
  [FAIL] at rest its hem stands off by 207 mm (plumb 186), for [(0.759634, 0.199448), (0.752373, 0.197502), (0.619912, 0.160974), (0.751945, 0.159332)]
  [FAIL] at rest its hem stands off by 213 mm (plumb 183), for [(0.757941, 0.200085), (0.757376, 0.192234), (0.763946, 0.157316), (0.621662, 0.156376)]
  [FAIL] at rest its hem stands off by 237 mm (plumb 217), for [(0.736982, 0.222723), (0.742936, 0.208964), (0.741691, 0.185375), (0.757956, 0.158718)]
  [FAIL] at rest its hem stands off by 241 mm (plumb 232), for [(0.728638, 0.232187), (0.73211, 0.22047), (0.737782, 0.192901), (0.48501, 0.172545)]
  [FAIL] at rest its hem stands off by 221 mm (plumb 204), for [(0.747162, 0.213313), (0.742486, 0.20879), (0.747088, 0.167945), (0.759863, 0.167276)]
  [FAIL] CF10 ok   ... and at rest its hem hangs 9.3 cm behind his calf, where his tunic ends the cloth is 3.6 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 7.5 cm behind his calf, where his tunic ends the cloth is 3.8 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 11.4 cm behind his calf, where his tunic ends the cloth is 5.8 cm behind that
  [FAIL] CF10 BAD  ... and at rest its hem hangs 12.0 cm behind his calf, where his tunic ends the cloth is 6.5 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 10.1 cm behind his calf, where his tunic ends the cloth is 4.5 cm behind that
  [FAIL] CF10 ok   ... and at rest its hem hangs 6.9 cm behind his calf, where his tunic ends the cloth is 3.3 cm behind that
  [FAIL] CF9 ok   planted, one stiff piece: 65.7 cm
  [FAIL] CF10 ok   planted, the hem held out: 36.3 cm
  [FAIL] the board ends 0.69 down the cloak, which gives way by 105 mm there
  [FAIL] CF8 ok   planted, the board does not go with the cloth: that is 53.8 cm before it
```

## Notes
- test_cloak_falls on 384134c3: 65 of 68 again, other ones: CF3 (short at a run) is green now; CF2 is red instead, cloak and mail+cloak at a run each turn back by more than 100 mm once in 4 s (they hang between 94 and 258 mm out); CF10 reads 12.0 cm behind his calf, at the limit of 12. eb1893dd (claude/prod-weapons-cloak) runs next.

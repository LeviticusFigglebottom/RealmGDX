# Result 0101_134926_rooms-joinhi-p4_gt3 (FINAL, 14:29 UTC, by GT3)
- branch: claude/prod-rooms-pieces @ 7d6f0de03; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_life_house_inside

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_house_inside | PASS | 251 | 5.3 | 1 |
| test_z_belorgard_fit | **red** | 1667 | 4.7 | 1 |

test_z_belorgard_fit:
```
FAIL FIT8 E does what the HUD's words say: 60 contradictions, 0 silent spots (planted: '[@interact] Look over the millpond' vs the barrow caught=true, the old reach caught=true)  [(-28.0,-20.5) says [@sit] Sit down, does nothing; (-26.5,-25.0) says [@interact] Talk to Pip Larkspur   [@sit] Sit down, does pick:talk; (-26.5,-23.5) says [@interact] Talk to Tobble Brask   [@sit] Sit down, does pick:ta
```

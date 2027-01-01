# Result 0101_082522_bakery-a-p4_gt4 (FINAL)
- branch: claude/prod-rooms-bakery-p4; run on 9ba3c102, 9c31c9e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

**test_z_belorgard_fit on 9ba3c102: 8 of 9. FIT8 is red in 68 spots, and it is not the bakery: the base before it, 9c31c9e7, has the same row red, also 68 spots, and the six it prints by place are the same six.** All the spots it names lie in the Flagon's own hall (x -26.5 to -25, z -26.5 to -20.5) and all say the same: "[@sit] Sit down, does nothing". The suite holds every line on the screen against what E does (`key_use`), and sitting has its own key, so on a bench of the hall the two cannot agree. The row should leave out lines of another key (`[@sit]`). FIT1 to FIT4, FIT6 and FIT7 are green on the bakery.
test_two_rooms and test_every_script_loads are green on 9ba3c102.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_two_rooms | - | PASS | 700 | 5.2 | 0 | - | 9ba3c102 |
| test_z_belorgard_fit | - | RED (exit 1) | 1208 | 4.4 | 0 | - | 9ba3c102 |
| test_every_script_loads | - | PASS | 142 | 3.1 | 0 | - | 9ba3c102 |
| test_z_belorgard_fit (base 9c31c9e7, before the bakery) | - | RED (exit 1) | 1150 | 4.4 | 0 | - | 9c31c9e7 |

test_z_belorgard_fit, the failing lines:
```
FAIL FIT8 E does what the HUD's words say: 68 contradictions, 0 silent spots (planted: '[@interact] Look over the millpond' vs the barrow caught=true, the old reach caught=true)  [(-26.5,-26.5) says [@sit] Sit down, does nothing; (-26.5,-25.0) says [@sit] Sit down, does nothing; (-26.5,-23.5) says [@sit] Sit down, does nothing; (-26.5,-22.0) says [@sit] Sit down, does nothing; (-26.5,-20.5) says [@sit] Sit down, does nothing; (-25.0,-26.5) says [@sit] Sit down, does nothing {  }]
Z BELORGARD FIT: 8/9 passed
```

test_z_belorgard_fit (base 9c31c9e7, before the bakery), the failing lines:
```
FAIL FIT8 E does what the HUD's words say: 68 contradictions, 0 silent spots (planted: '[@interact] Look over the millpond' vs the barrow caught=true, the old reach caught=true)  [(-26.5,-26.5) says [@sit] Sit down, does nothing; (-26.5,-25.0) says [@sit] Sit down, does nothing; (-26.5,-23.5) says [@sit] Sit down, does nothing; (-26.5,-22.0) says [@sit] Sit down, does nothing; (-26.5,-20.5) says [@sit] Sit down, does nothing; (-25.0,-26.5) says [@sit] Sit down, does nothing {  }]
Z BELORGARD FIT: 8/9 passed
```

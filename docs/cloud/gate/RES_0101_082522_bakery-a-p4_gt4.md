# Result 0101_082522_bakery-a-p4_gt4 (part, 08:55 UTC, 1 to come)
- branch: claude/prod-rooms-bakery-p4; run on 9ba3c102; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_two_rooms | - | PASS | 700 | 5.2 | 0 | - | 9ba3c102 |
| test_z_belorgard_fit | - | RED (exit 1) | 1208 | 4.4 | 0 | - | 9ba3c102 |

test_z_belorgard_fit, the failing lines:
```
FAIL FIT8 E does what the HUD's words say: 68 contradictions, 0 silent spots (planted: '[@interact] Look over the millpond' vs the barrow caught=true, the old reach caught=true)  [(-26.5,-26.5) says [@sit] Sit down, does nothing; (-26.5,-25.0) says [@sit] Sit down, does nothing; (-26.5,-23.5) says [@sit] Sit down, does nothing; (-26.5,-22.0) says [@sit] Sit down, does nothing; (-26.5,-20.5) says [@sit] Sit down, does nothing; (-25.0,-26.5) says [@sit] Sit down, does nothing {  }]
Z BELORGARD FIT: 8/9 passed
```

To come: test_every_script_loads

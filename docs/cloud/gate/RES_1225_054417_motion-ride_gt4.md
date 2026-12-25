# Result 1225_054417_motion-ride_gt4 (part, 05:50 UTC, 3 to come)
- branch: claude/prod-motion-ride; run on c735d44e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 46 | 2.9 | 0 | - | c735d44e |
| test_horse_river_country | - | RED (exit 1) | 233 | 4.5 | 0 | 1415 | c735d44e |

test_horse_river_country, the failing lines:
```
FAIL CR4 planted: looking level she takes a hill's steps for walls  [0 of 2]
FAIL CR5 through a shallow she wades and comes out beyond it  [0 lines, 0 ridden; bad []; all []]
```

To come: test_valley_mounts, test_ride_beats_running, test_saddle_pass

# Result 1225_053535_motion-ride_gt4 (part, 05:45 UTC, 1 to come)
- branch: claude/prod-motion-ride; run on be87aa1e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_horse_ride, 92 of 93: the same red as on 2860be850 (GT3), to the centimetre** (WALL, the hill of half-metre steps: 26.9 m against 38.6 m, 0.00 m aside). Between the two commits only tests and `rig_actor.gd` changed, no line of the horse's.

test_valley_mounts and test_ride_beats_running are not run here: c735d44ed replaces this commit (RES_1225_054417_motion-ride_gt4).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | RED (exit 1) | 45 | 2.9 | 0 | - | be87aa1e |

test_horse_ride, the failing lines:
```
  [FAIL] WALL :: up a hill of half-metre steps she gallops as up a smooth one, straight on — 26.9 m and 38.6 m, 0.00 m aside
SUMMARY 92/93
```

To come: test_horse_river_country

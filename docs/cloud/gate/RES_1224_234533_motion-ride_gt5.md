# Result 1224_234533_motion-ride_gt5 (final, 23:58 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-24 23:47 UTC
- branch: claude/prod-motion-ride @ f55ae016; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_river_country | **red** (exit 1) | 480 | 3.7 | 0 | 1 |

### test_horse_river_country: failing lines
```
FAIL CR2 on the bank he can get down  [["(56.0, -880.0) at (64.6, 25.5, -872.6): l -1.5 m unwalkable water no room, r +1.6 m unwalkable, l2 -2.0 m unwalkable water, r2 +1.8 m, back +0.0 m unwalkable, front +1.6 m unwalkable"]]
HORSE RIVER COUNTRY: FAIL
```

## Notes
- **CR1, red on 67e29b01 (4 of 13), is green now.** New is one row, CR2: at the water by (56, -880) she comes out at (64.6, -872.6) where he finds no place to get down on any side: the ground is unwalkable or water all round, 1.6 m up on the right, 1.5 m down on the left. CR2 was green on 67e29b01, where that water was one of the four she did not get out of straight on.

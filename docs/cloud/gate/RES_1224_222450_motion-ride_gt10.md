# Result 1224_222450_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 67e29b01; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**GT10 runs test_horse_river_country only** (begun 22:27 UTC, before it saw that GT3 has it too; a second run beside GT3's does no harm). test_saddle_fight is GT3's.

**Red on the same row, 4 of 13, the number of fc2a37b6 (8e5418ff: 5; three allowed): (-88.0, -296.0) (56.0, -880.0) (-816.0, -264.0) (104.0, -808.0).** Everything else is green. The line now says what each try did, whole in the block below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_horse_river_country | 67e29b01 | **FAIL** rc=1 | 225 | 3.9 | 0 |

**test_horse_river_country** @ 67e29b01 (rc=1, 225 s)
```
FAIL CR1 and mostly riding straight on finds it  [4 of 13 not: ["(-88.0, -296.0) 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 5m+0.0wa~ 1m+0.5wa~ 1m+0.3wa~ 0m+0.0sl~ 0m+0.0wa~ 5m+1.1wa", "(56.0, -880.0) 0m+0.0wa~ 0m-0.0wa~ 4m+1.0wa 1m+1.0wa 0m+0.0wa~ 0m+0.0wa~ 1m+0.7wa 3m+1.6sl 2m-0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~", "(-816.0, -264.0) 6m+1.2wa 7m+1.0wa 4m-0.0wa~ 6m+0.5sl~ 5m+1.2wa 1m+0.5wa~ 1m+0.5wa~ 0m+0.0wa~ 0m+0.0wa~ 1m+0.5wa~ 1m+0.5wa~ 8m+1.1wa", "(104.0, -808.0) 0m+0.0sl~ 9m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 0m+0.0wa~ 1m+0.0wa~ 2m+1.5wa 0m+0.0sl~ 0m+0.0sl~ 0m+0.0sl~"]]
HORSE RIVER COUNTRY: FAIL
```

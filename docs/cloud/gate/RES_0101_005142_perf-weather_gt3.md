# Result 0101_005142_perf-weather_gt3 (part, 2 to come, 01:24 UTC, by GT3)
- branch: claude/prod-perf-card-p4 @ fd582e65f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_waters.base, MY_COPY_waters.branch.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_built_waters_weather: 9 of 10, one red: `FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]`.** Both numbers in the row are as wanted (no frost, more than 0.2 m under the surface), so what fails is the third condition, `a.in_water`. The row waits 60 drawn frames after he is set there; headless those can be very short, and the row was once red for want of time before (an older page: "he stands -0.11 under it"). Every weather row before it is green. It runs once more.

**It is red a second time with the very same numbers (01:22 UTC), so not chance.** The row also asks for `bw.frost == 0.0` exactly while it prints two decimals: a remainder of a thousandth would fail it as well as the water flag. A copy that prints both to the last digit runs now, here and on plain fab4e31a8e.

9 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_built_waters_weather | **red** | 189 | 4.6 | 2 |
| test_built_waters_weather.again | **red** | 193 | 4.6 | 1 |
| test_every_script_loads | PASS | 121 | 3.1 | 2 |
| test_we_roads_unit | PASS | 38 | 3.2 | 2 |
| test_we_start_season | PASS | 40 | 3.3 | 2 |
| test_we_water_unit | PASS | 142 | 4.0 | 2 |
| test_weather_acts | PASS | 36 | 3.2 | 1 |
| test_weather_carry | PASS | 37 | 3.2 | 2 |
| test_weather_climate_integrated | PASS | 36 | 3.2 | 2 |
| test_weather_lands | PASS | 36 | 3.2 | 2 |
| test_weather_turns | PASS | 99 | 3.2 | 2 |

test_built_waters_weather:
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
```

test_built_waters_weather.again:
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
```

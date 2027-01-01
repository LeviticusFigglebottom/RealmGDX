# Result 0101_005142_perf-weather_gt3 (FINAL, 01:30 UTC, by GT3)
- branch: claude/prod-perf-card-p4 @ fd582e65f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_built_waters_weather W4 is NOT this branch's: plain fab4e31a8e (batch 11) is red in the same row with the same numbers.** The branch itself says the same to the last digit. Everything else of GT3's part of this list is green. What a copy of the test with exact prints (not pushed) says on the base, at the row and on each of the six days after:

```
frost 0.000000000  in_water false  depth 0.312
```

So the ice is truly gone and he stands 31 cm under the surface, and the game still does not take the fountain for water, a week later as little as at once. It is no matter of waiting (my first guess) and no remainder of frost (my second). It is a fault of the game, old, and small: **at the end of this test the square's fountain is no water to the hero who stands in it.** Whether it was water before the frost, or only the frost, the save or the load takes it away, the test does not ask and I have not tried. The row after it, "he climbs out over the rim", is green for nothing then. For NATURE or whoever has the built waters.

**test_built_waters_weather: 9 of 10, one red: `FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]`.** Both numbers in the row are as wanted (no frost, more than 0.2 m under the surface), so what fails is the third condition, `a.in_water`. The row waits 60 drawn frames after he is set there; headless those can be very short, and the row was once red for want of time before (an older page: "he stands -0.11 under it"). Every weather row before it is green. (Written before the second run.)


9 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_waters.base | **red** | 196 | 4.6 | 2 |
| MY_COPY_waters.branch | **red** | 196 | 4.5 | 2 |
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

MY_COPY_waters.base:
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
```

MY_COPY_waters.branch:
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
```

test_built_waters_weather:
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
```

test_built_waters_weather.again:
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
```

# Result 1231_184802_quests-c_gt4 (part, 19:27 UTC, 2 to come)
- branch: claude/prod-quests-p4; run on 91017bd3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 14

Run on 91017bd3, the newest head of the branch (quests-h). test_wagon_and_boy is on the page of quests-d; test_every_script_loads here answers quests-e too.

**test_every_script_loads, red, three causes, the lane's own (from ea5f3dfb on); 12 scripts of 3879 do not load:**
- **region_ride.gd:67** calls `orient.line().beat()`; `beat()` in orientation_line.gd:1005 now wants the slot. Nine tools hang on it: settlement_walk, biome_tour, country_tour, nature_tour, region_journey, region_tour, climb_film, horse_comes_film, walk_film.
- **tests/ui/test_compass_goal.gd** 144: `ScreenWords` is not declared there (elsewhere it is `const ScreenWords := preload("res://ui/kit/screen_words.gd")`); 159: `step` is not declared.
- **tests/slice_ws1/test_your_place.gd:139**: `ScreenWords` again.
So test_compass_goal and test_your_place cannot run at all on this commit.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | RED (exit 1) | 246 | 3.2 | 14 | - | 91017bd3 |

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/region/region_ride.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://world/region/tools/nature_tour.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://world/region/tools/region_tour.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://world/region/tools/region_tour.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://world/settlement/tools/settlement_walk.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/region/region_ride.gd".
SCRIPT ERROR: Parse Error: Too few arguments for "beat()" call. Expected at least 1 but received 0.
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/motion/walk_film.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/motion/walk_film.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tools/region/region_ride.gd".
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "step" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
FAIL ES0 3879 scripts load  [res://world/settlement/tools/settlement_walk.gd, res://world/region/tools/biome_tour.gd, res://world/region/tools/country_tour.gd, res://world/region/tools/nature_tour.gd, res://world/region/tools/region_journey.gd, res://world/region/tools/region_tour.gd, res://tools/region/region_ride.gd, res://tools/motion/climb_film.gd, res://tools/motion/horse_comes_film.gd, res://tools/motion/walk_film.gd, res://tests/ui/test_compass_goal.gd, res://tests/slice_ws1/test_your_place.gd]
```

To come: test_orientation_line, test_guided_road_laws

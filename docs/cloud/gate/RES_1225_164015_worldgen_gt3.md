# Result 1225_164015_worldgen_gt3 (part, 6 to come, 17:07 UTC, by GT3)
- branch: claude/prod-worldgen-horse @ bad9e4fc6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads, test_horse_comes_back, test_horse_river_country, test_kept_ground, test_kept_ground_newer, test_valley_mounts.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_home_land: GREEN.**

**test_horse_comes_back runs on, but HB3 is already red (whole output so far):** the horse goes down from the road to the water, and on the way up she stands still at (-81.2, 0.7, 11.8), between (-79.4, 12.6) and (-84.0, 10.6), refusal `slope`. That is the upper half of the way up, past HALFWAY; the lower half from the water she does. HB2, HB4, HB5 pass.
           she stood at (-75.6, -1.2, 11.2) on the way from (-75.2, 11.0) to (-79.4, 12.6): slope
      [PASS] HB2 :: planted: on ground 3 the same ride from the water to the road is refused
      [PASS] HB4 :: planted: no square inside the parapet counts as reached (0)
           she stood at (-81.2, 0.7, 11.8) on the way from (-79.4, 12.6) to (-84.0, 10.6): slope
      [FAIL] HB3 :: down from the road to the water true, up again false
      [PASS] HB5 :: planted: down a ledge and never up again, she is held at [[], ["(-28, -22) x3", "(-2, -46) x2"], ["(-28, -22) x3"], [], ["(-45, 131) x1", "(-50, 134) x1"], ["(-28, -22) x3", "(-2, -46) x2"], ["(-28, -22) x3", "(-40, 9) x1"], ["(-40, 9) x1"]]

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_home_land | PASS | 763 | 4.9 | 1 |

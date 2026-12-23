# Result 1223_164043_weapons-slopesP1 (final)
- branch: claude/prod-slopes-keep @ 486f8fb4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 0 red; SCRIPT ERROR 0

**All four green on 486f8fb4, no script error: test_out_of_the_water, test_every_place_stands_b, test_every_place_stands_c, test_every_script_loads.** The two place suites took 1411 and 1486 s here with three jobs beside; a time limit under 30 min would cut them off.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 104 | 2.3 | 0 | - | 486f8fb4 |
| test_every_place_stands_b | - | PASS | 1411 | 3.9 | 0 | 122 | 486f8fb4 |
| test_out_of_the_water | - | PASS | 941 | 3.5 | 0 | 122 | 486f8fb4 |
| test_every_place_stands_c | - | PASS | 1486 | 3.8 | 0 | 122 | 486f8fb4 |

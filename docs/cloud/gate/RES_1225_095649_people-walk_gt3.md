# Result 1225_095649_people-walk_gt3 (part, 4 to come, 10:17 UTC, by GT3)
- branch: claude/prod-people-walk @ b81eb5058; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_cover, test_elbows, test_headgear, test_land_dress.** Whoever takes one of these: name it in your RES file, and it leaves this list.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_place_folk_walk

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_body_rules | PASS | 52 | 3.0 | 2 |
| test_every_script_loads | PASS | 126 | 3.0 | 2 |
| test_place_folk | PASS | 97 | 3.1 | 1 |
| test_place_folk_walk | **red** | 814 | 4.8 | 1 |

test_place_folk_walk:
```
FAIL FW9 sulfur_vent saved half way between two works, he is at his work after the load  [half way: true; at 12.01 due at person:scraper (847.8347, 65.31885, -16.45704), stands at (847.0563, 65.31885, -18.11096)]
FAIL FW9 windmill saved half way between two works, he is at his work after the load  [half way: true; at 11.50 due at watch (351.8302, 26.905, 318.0994), stands at (356.1436, 26.78, 314.6346)]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 36, "dropped": 26, "make_ms_max": 3396.025, "set_ms_max": 48.278, "faces": 30596 }]
```

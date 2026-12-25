# Result 1225_095649_people-walk_gt3 (part, 1 to come, 10:31 UTC, by GT3)
- branch: claude/prod-people-walk @ b81eb5058; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_cover.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_place_folk_walk: 24 of 26; both reds are FW9 and both are the test's clock, not the folk.** In FW9 he is called back 0.15 h before the hour of his next work, saved half way and loaded. In the two red places that hour comes WHILE the test waits (60 + 80 frames and the walk up to the place) and it asks where he is due just after it:
- sulfur_vent: his turn is at 12.00, asked at 12.01. He stands at (847.0563, 65.31885, -18.11096), 5 cm from his old spot "work" (847.0346, .., -18.15703), so he has just set out for person:scraper, 1.8 m on.
- windmill: his turn is at 11.50, asked at 11.50. He stands exactly at his old spot person:miller; the way to "watch" is before him.
- spore_shrine: green.

So after the load he does stand at what was his by the hour, and starts for the next on time. Mend: set the hour back again after the load, or ask only once he is not `on_way` and some seconds have gone (as FW3 does). The "SCRIPT ERROR 1" of this row is only the wording of BS7 ("no SCRIPT ERROR", passed).

6 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_place_folk_walk

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_body_rules | PASS | 52 | 3.0 | 2 |
| test_elbows | PASS | 103 | 3.1 | 2 |
| test_every_script_loads | PASS | 126 | 3.0 | 2 |
| test_headgear | PASS | 119 | 3.0 | 2 |
| test_land_dress | PASS | 42 | 3.0 | 2 |
| test_place_folk | PASS | 97 | 3.1 | 1 |
| test_place_folk_walk | **red** | 814 | 4.8 | 1 |

test_place_folk_walk:
```
FAIL FW9 sulfur_vent saved half way between two works, he is at his work after the load  [half way: true; at 12.01 due at person:scraper (847.8347, 65.31885, -16.45704), stands at (847.0563, 65.31885, -18.11096)]
FAIL FW9 windmill saved half way between two works, he is at his work after the load  [half way: true; at 11.50 due at watch (351.8302, 26.905, 318.0994), stands at (356.1436, 26.78, 314.6346)]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 36, "dropped": 26, "make_ms_max": 3396.025, "set_ms_max": 48.278, "faces": 30596 }]
```

# Result 1223_122952_weapons-batch4a (final)
- branch: claude/pc-one-batch4 @ aaf29368; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 7 pass, 1 red; SCRIPT ERROR 0

**data_tools 97 of 99 on aaf29368; the seven red gates of batch 3a are cured. The two left have one cause: the parity fixture of mod_lint is stale** (tools/mod_lint/tests/expected.json does not know the `sweep` attack that data/ai/combat_enemies.json has now).
Mend, one command: `python3 tools/mod_lint/tests/gen_expected.py`, and commit the file. Tried here (not pushed): 30 lines added, nothing else changed, and the gate's own --check then says "up to date". It came with 3af6cd17 and 03400f5b, Ser Aldric's sweep.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_aldric_sweep | --fixed-fps 60 | PASS | 113 | 3.1 | 0 | 122 | aaf29368 |
| test_bout_and_guard | - | PASS | 131 | 4.2 | 0 | 122 | aaf29368 |
| test_door_in_a_fight | - | PASS | 97 | 3.4 | 0 | 122 | aaf29368 |
| test_every_script_loads | - | PASS | 93 | 2.1 | 0 | - | aaf29368 |
| test_key_as_told | - | PASS | 87 | 3.2 | 0 | 122 | aaf29368 |
| data_tools | - | RED (exit 1) | 792 | 2.1 | 0 | - | aaf29368 |
| test_orientation_live | - | PASS | 222 | 4.4 | 0 | 366 | aaf29368 |
| test_pressed_home | - | PASS | 2 | 0.0 | 0 | - | aaf29368 |

data_tools, the failing lines:
```
15 passed in 0.91s
28 passed in 0.76s
321 passed in 1.73s
39 passed in 0.30s
19 passed in 0.29s
25 passed in 0.14s
21 passed in 0.14s
3 passed in 0.04s
48 passed, 1 skipped in 6.12s
17 passed in 0.09s
23 passed, 1 skipped in 2.84s
50 passed in 16.61s
18 passed in 0.11s
19 passed in 0.10s
20 passed in 0.26s
10 passed in 0.04s
30 passed in 54.31s
11 passed in 0.52s
19 passed in 0.05s
5 passed in 0.02s
14 passed in 0.16s
18 passed in 67.33s (0:01:07)
22 passed in 0.16s
27 passed in 5.22s
15 passed in 0.09s
14 passed in 0.29s
14 passed in 0.44s
12 passed in 4.71s
407 passed in 28.77s
11 passed in 0.07s
```

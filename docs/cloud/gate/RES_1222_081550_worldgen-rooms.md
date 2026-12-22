# Result 1222_081550_worldgen-rooms
- branch: claude/prod-worldgen-rooms @ 3cb4b05ce0d49f8c429f0a140d8b8626c0c0de8e; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs on 4 cores
- all three are not rows in run_godot_headless_ci.ps1: run directly with `--script` (exit code is the verdict)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_culture_forms | PASS | 16 | |
| test_settlement_doors | PASS 30/30 | 307 | (93 s on prod-perf-graphics earlier; load here ~5) |
| test_house_room | **FAIL** (4 of 6 kinds, 120 homes) | 614 | slowest suite in the queue: 10 min under load |

test_house_room failing lines (vs 39e0530c: 13 homes without the room, now 8; the longhouse door is fixed; fenfolk w1 is new):
```
FAIL croft: 1 of 20 without the room (least open floor 3.0 m) fenfolk w1: way to the bed_double under 0.6 m
FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
FAIL longhouse: 4 of 20 without the room (least open floor 3.0 m) clanfolk w3: way to the hearth under 0.8 m, way to the bed_double under 0.8 m, way to the bed under 0.8 m
FAIL smithy_house: 1 of 20 without the room (least open floor 3.0 m) fenfolk w1: way to the bed_double under 0.6 m
SUMMARY 4 FAILED (120 homes)
```
Base: the test is new on this line (absent at merge-base 0977ea4b), so no base verdict.

- SCRIPT ERROR: 0; engine orphans: none reported

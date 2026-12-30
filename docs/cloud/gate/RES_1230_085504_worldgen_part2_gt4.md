# Result 1230_085504_worldgen_part2_gt4 (final)
- branch: claude/prod-country-b11; run on a304b320; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lay_work | - | PASS | 202 | 3.2 | 0 | - | a304b320 |
| test_quarter_edge | - | PASS | 104 | 3.0 | 0 | - | a304b320 |
| test_quarter_edge_places | - | RED (exit -15) | 111 | 3.1 | 0 | - | a304b320 |

test_quarter_edge_places, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

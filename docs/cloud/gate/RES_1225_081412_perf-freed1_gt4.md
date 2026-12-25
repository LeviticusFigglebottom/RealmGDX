# Result 1225_081412_perf-freed1_gt4 (final)
- branch: claude/prod-perf-freed; run on 960e7c32; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_site_out | - | PASS | 46 | 2.9 | 0 | - | 960e7c32 |
| test_every_script_loads | - | PASS | 177 | 2.8 | 0 | - | 960e7c32 |

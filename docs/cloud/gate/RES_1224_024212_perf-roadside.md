# Result 1224_024212_perf-roadside (final, 17:15 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-24 02:45 UTC
- branch: claude/prod-perf-roadside @ 0b864d6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_roadside | PASS | 53 | 2.9 | 0 | 0 |
| test_no_read_back | PASS | 102 | 3.5 | 0 | 3 |
| test_every_script_loads | PASS | 130 | 2.2 | 0 | 0 |
| test_region_sweep | PASS | 671 | 3.4 | 0 | 0 |


## Notes
- test_country_holds runs only on this branch's newer commit b88ca773, in 1224_025925_perf-arrive-joined. test_region_sweep is green here, close to its limit: 1328 / 1924 / 1385 MB, +47 (48 allowed; b5327e20 +49, trunk 5db69a54 +43).
- test_arrival_view had no result when the usage limit struck; it runs on the newer b88ca773 in 1224_025925_perf-arrive-joined.

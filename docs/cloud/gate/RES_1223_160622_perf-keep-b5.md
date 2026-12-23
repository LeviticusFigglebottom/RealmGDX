# Result 1223_160622_perf-keep-b5 (partial, 16:22 UTC, by GT5; 6 of 11)
- taken by GT5, 2026-12-23 16:08 UTC
- branch: claude/prod-perf-keep @ 3bc13753; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 141 | 2.2 | 0 | 0 |
| test_valley_ground | PASS | 139 | 2.2 | 0 | 0 |
| test_settlement_actors | **red** (exit 1) | 85 | 2.2 | 0 | 0 |
| test_far_water | PASS | 109 | 2.2 | 0 | 0 |
| test_region_sites | PASS | 175 | 3.1 | 0 | 0 |
| test_region_far | PASS | 348 | 4.6 | 0 | 0 |

Still to come: test_region_stream_cost, test_region_safety, test_region_pages, test_settlement_doors, test_country_holds

### test_settlement_actors: failing lines
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
```

## Notes
- test_settlement_actors: only the planted row of seed 4, as on batch 2 and batch 4 (the game's own row holds); test_valley_ground, red on batch 4, is green here.

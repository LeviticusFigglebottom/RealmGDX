# Result 1223_160622_perf-keep-b5 (final, 16:44 UTC, by GT5; 11 of 11)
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
| test_region_pages | **red** (exit 1) | 357 | 3.4 | 0 | 1 |
| test_region_stream_cost | PASS | 342 | 4.7 | 0 | 0 |
| test_region_safety | PASS | 343 | 3.5 | 0 | 1 |
| test_settlement_doors | PASS | 343 | 4.6 | 0 | 0 |
| test_country_holds | PASS | 557 | 6.4 | 0 | 0 |



### test_settlement_actors: failing lines
```
FAIL seed 4: every leg of a walk follows a street or a link (0 astray); without links 0 are found astray
FAILED (1)
```

### test_region_pages: failing lines
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (268bc68b7cbdfc01; shipped -; read this run: on false, off false, user:voxel_field_97006a3beab4ad31e450163b.bin and user:voxel_field_97006a3beab4ad31e450163b.bin)
REGION PAGES: 1 FAILED
```

### test_region_safety: 2 lines
```
ok   R1 a teleport into the country is held (89 frames, least 0.300 m over the design) and set down on live ground ((600.0, 30.01756, 100.0))
ok   R1 the loading card came up 554 ms into the 2908 ms hold and is gone once he is set down
```

## Notes
- test_settlement_actors: only the planted row of seed 4, as on batch 2 and batch 4 (the game's own row holds); test_valley_ground, red on batch 4, is green here.
- **test_region_pages: Belorgard's shipped field cache does not fit this commit: it names voxel_field_97006a3b..., the shipped folder has none by that name, so the field is made anew at a first start.** The cells are right (268bc68b7cbdfc01 both ways). Bake it: tools/ci/shipped_cache_check.sh --write. The row was green on c2b24555.
- test_region_safety: the hold after a teleport into the country is 2.9 s here (14.0 and 15.3 s on c2b24555, 3.5 s before the slopes): mended.

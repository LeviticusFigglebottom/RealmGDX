# Result 1230_111443_dungeons_gt5 (final, 11:51 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-30 11:16 UTC
- **RED twice: test_valley_site_dungeon_mount, SM8 only (24 of 25). The test's, not the dungeons':** a copy that waits 90 s instead of 8 for the country's workers passes 25 of 25 on this commit, so nothing is left behind. ca07e9a4e8 and be8267c92b mend it (60 s); both are in a73f4df0 and not in this branch.
- branch: claude/prod-dungeons-r29 @ 38f78855; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_site_puzzles | PASS | 287 | 3.3 | 0 | 0 |
| test_delve_settings | PASS | 45 | 3.2 | 0 | 0 |
| test_valley_site_dungeon_mount | **red** (exit 1) | 335 | 6.5 | 0 | 3 |
| test_valley_site_dungeon_mount_again | **red** (exit 1) | 363 | 6.2 | 0 | 3 |
| test_valley_site_dungeon_mount_on_base | PASS | 380 | 6.1 | 0 | 3 |
| test_valley_site_dungeon_mount_waits_90_s | PASS | 319 | 6.2 | 0 | 3 |





### test_valley_site_dungeon_mount: failing lines
```
  [FAIL] SM8 unmounting every level leaves no site node and no orphan Site_settlement_hamlet_2_g-1_-1 (Node3D), SiteCollision_settlement_hamlet_2_g-1_-1 (StaticBody3D), SiteCollision_settlement_hamlet_2_g-1_-2 (StaticBody3D), Site_settlement_hamlet_2_g-1_-2 (Node3D), SiteCollision_settlement_hamlet_2_g-2_-2 (StaticBody3D), SiteCollision_poi_waystation_799_-237 (StaticBody3D), Site_settlement_hamlet_2_g-2_-2 (Node3D), Site_poi_waystation_799_-237 (Node3D), SiteCollision_settlement_hamlet_2_g-3_-1 (StaticBody3D), Site_settlement_hamlet_2_g-3_-1 (Node3D), Stall (Node3D settlement_stall.gd), Site_settlement_hamlet_2_c (Node3D),  (Node3D voxel_overworld.gd), Block_2_0_1_1 (Node3D)
SUMMARY: 24/25 PASS, 1 FAIL
```

### test_valley_site_dungeon_mount_again: failing lines
```
  [FAIL] SM8 unmounting every level leaves no site node and no orphan Site_settlement_hamlet_2_g0_-2 (Node3D), Site_settlement_hamlet_2_g1_-2 (Node3D), SiteCollision_settlement_hamlet_2_g0_-2 (StaticBody3D), Site_settlement_hamlet_2_g1_-1 (Node3D)
SUMMARY: 24/25 PASS, 1 FAIL
```

## Notes
- test_site_composer, test_last_procession, test_last_procession_live: GT7 claimed them first.

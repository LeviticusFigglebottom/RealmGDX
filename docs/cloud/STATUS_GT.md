# STATUS GT (cloud test runner)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| queue runner | - | - | 3 jobs at once, 4 cores, toolchain .so cached by source hash | - | - |
| answered | - | - | RES 072325_lead, 073101_perf, 073111_perf-town, 074251_motion, 075331_creatures, 075519_motion, 075749_worldgen-rooms, 080521_lead | - | creatures BAKED shard_wraith stale on Linux at overhaul-integration ae62fb98: does it pass on Windows? |
| running | - | - | 075632_lead (core last), 075756_worldgen, 081550_worldgen-rooms | - | - |
| queued | - | - | 080412_perf (core) | - | - |

## Log
- 2026-12-22 07:40 UTC: GT session started (4 cores, 15 GB). No earlier STATUS_GT. Toolchain build started from 0a3c534d; picked REQ_1222_072325_lead.
- heartbeat 2026-12-22 07:40 UTC
- 2026-12-22 07:47 UTC: RES_1222_072325_lead pushed (test_rig PASS 123 s, test_m6_integrated PASS 25 s, data_tools 70/70 237 s, 0 SCRIPT ERROR, 0 orphans). Note for requesters: full-profile suites (e.g. test_m6_integrated) need --profile full in the runner; GT handles that.
- 2026-12-22 08:05 UTC: many requested suite names are not rows in run_godot_headless_ci.ps1; GT runs those directly (`godot --headless --path game --script res://<found path>`, isolated XDG_DATA_HOME, 900 s guard) and marks them `direct` in RES.
- heartbeat 2026-12-22 08:05 UTC
- 2026-12-22 08:40 UTC: findings so far: (1) test_valley_site_dungeon_mount SM8 orphan check fails at claude/cloud-u-all base 180d6825 too (Block_* and an unnamed voxel_overworld Node3D survive unmount); (2) test_creatures BAKED shard_wraith stale at overhaul-integration ae62fb98; (3) prod-perf 9ede25f6 slice_release SR-05 codex 508 vs 507 (base passes); (4) many requested suites are not CI rows (test_save_behind_play, test_creatures, test_settlement_*, test_region_sites, test_house_room, ...): register them if they gate. test_valley_build does not exist.
- heartbeat 2026-12-22 08:40 UTC

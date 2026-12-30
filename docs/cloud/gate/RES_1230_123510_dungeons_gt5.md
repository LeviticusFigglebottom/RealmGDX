# Result 1230_123510_dungeons_gt5 (final, 12:51 UTC, by GT5; 5 of 5)
- taken by GT5, 2026-12-30 12:35 UTC
- **RED: test_site_composer, 7 of 54 rows, twice, the same seven to the letter**. made_undermining_2 'space' (L0R07 62<64) was red on e678b159 too (GT11B). **New since e678b159: made_bearers_fire_1 and _2, each 'walk', 'space' and 'play': the stair K00 on level 0 cannot be reached (STAIR_FOOT_UNREACHABLE, STAIR_VOXEL_WIDTH 2) and the way out is not reached from the boss's room;** in place of bearers_fire_2 'plan', red there.
- branch: claude/prod-dungeons-r29 @ c84e4162; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_slain_stay_down | PASS | 45 | 3.3 | 0 | 0 |
| test_delve_settings | PASS | 51 | 3.2 | 0 | 0 |
| test_db_bosses_unit | PASS | 73 | 3.3 | 0 | 0 |
| test_site_composer | **red** (exit 1) | 324 | 3.8 | 0 | 0 |
| test_site_composer_again | **red** (exit 1) | 265 | 3.8 | 0 | 0 |



### test_site_composer: failing lines
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L0 UNREACHABLE_LINK:K00@(41, 116, 137)", "L0 UNREACHABLE_LINK:K02@(42, 104, 79)", "L0 STAIR_VOXEL_WIDTH:K00:up:2", "L0 STAIR_FOOT_UNREACHABLE:K00:up", "L0 STAIR_TOP_UNREACHABLE:K00:up", "L1 HEADROOM_LOW:31<32@(561, 24, 162)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R02:56<64", "L1 FIGHT_ROOM_TIGHT:L1R03:56<96"]
  [FAIL] [CO2:made_bearers_fire_1] play -- ["the way out is not reached from the boss\'s room"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L0 UNREACHABLE_LINK:K00@(41, 116, 617)", "L0 UNREACHABLE_LINK:K02@(42, 104, 559)", "L0 STAIR_VOXEL_WIDTH:K00:up:2", "L0 STAIR_FOOT_UNREACHABLE:K00:up", "L0 STAIR_TOP_UNREACHABLE:K00:up", "L1 HEADROOM_LOW:31<32@(561, 24, 162)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:56<96"]
  [FAIL] [CO2:made_bearers_fire_2] play -- ["the way out is not reached from the boss\'s room"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 47/54 PASS, 7 FAIL
```

### test_site_composer_again: failing lines
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L0 UNREACHABLE_LINK:K00@(41, 116, 137)", "L0 UNREACHABLE_LINK:K02@(42, 104, 79)", "L0 STAIR_VOXEL_WIDTH:K00:up:2", "L0 STAIR_FOOT_UNREACHABLE:K00:up", "L0 STAIR_TOP_UNREACHABLE:K00:up", "L1 HEADROOM_LOW:31<32@(561, 24, 162)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R02:56<64", "L1 FIGHT_ROOM_TIGHT:L1R03:56<96"]
  [FAIL] [CO2:made_bearers_fire_1] play -- ["the way out is not reached from the boss\'s room"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L0 UNREACHABLE_LINK:K00@(41, 116, 617)", "L0 UNREACHABLE_LINK:K02@(42, 104, 559)", "L0 STAIR_VOXEL_WIDTH:K00:up:2", "L0 STAIR_FOOT_UNREACHABLE:K00:up", "L0 STAIR_TOP_UNREACHABLE:K00:up", "L1 HEADROOM_LOW:31<32@(561, 24, 162)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:56<96"]
  [FAIL] [CO2:made_bearers_fire_2] play -- ["the way out is not reached from the boss\'s room"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 47/54 PASS, 7 FAIL
```

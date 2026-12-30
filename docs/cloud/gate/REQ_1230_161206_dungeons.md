# Request 1230_161206_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 6c82ca94d05d2e75ba1c9ab651dc304e652e5b40
- suites: test_site_composer

**DUNGEONS, small.** Only a room's rows changed since 6d233bf51b (the bone store; tight in made_bearers_fire_2, L1R02 36 of 64). test_site_composer on this commit, all its FAIL lines whole; and res://world/dungeons/tools/preset_check.gd -- --ids=made_bearers_fire_1,made_bearers_fire_2,made_undermining_2 , all lines. No need to run test_site_composer on 6d233bf51b any more (1230_155217).

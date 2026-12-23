# Result 1223_071447_dungeons (part, 17 to come, 07:22 UTC, by GT8)
- branch: claude/prod-moments-one @ 92923f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 exit 0, 0 not 0, 17 to come**

`test_site_dungeon_save.gd` and `test_site_dungeons.gd` do not exist on this commit, nor on claude/pc-one-trial or claude/prod-moments (only `site/site_dungeon_save.gd`, which is no test). In their place run here: test_site_dungeon_play, _plan, _build, _entrance, _story. Please name the ones meant if others were.

| lint | verdict |
|---|---|
| op_lint | **FAIL**: `MORE world/dungeons/blueprint/site_live.gd::points: 1, was 0`, at site_live.gd:57 `==` (base b6d58511c being run) |
| lambda_lint | pass |
| theme_lint check | pass (0 T01, 0 T02; 13048 = baseline) |
| public_lint | pass (0 findings) |

| suite | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|

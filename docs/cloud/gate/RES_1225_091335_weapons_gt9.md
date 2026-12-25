# Result 1225_091335_weapons_gt9 (complete, by GT9)
- branch: claude/prod-weapons-watch @ 1a44d5f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 09:14 UTC: test_aim_clear, test_near_miss, test_throwing, test_projectile_aim.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_aim_clear | 1a44d5f3 | **NOT RUN** | 0 |  | 0 |
| test_near_miss | 1a44d5f3 | **NOT RUN** | 0 |  | 0 |
| test_throwing | 1a44d5f3 | **NOT RUN** | 0 |  | 0 |
| test_projectile_aim | 1a44d5f3 | **NOT RUN** | 0 |  | 0 |

**test_aim_clear** @ 1a44d5f3 (rc=-1, 0 s)
```
worktree: ble to write file docs/visual-audit/gear/before/06c_poses_spear_1920x1080.png
error: unable to write file docs/visual-audit/gear/before/06c_poses_spear_2560x1080.png
error: unable to write file docs/visual-audit/gear/before/06d_poses_bow_1920x1080.png
error: unable to write file docs/visual-audit/gear/before/06d_poses_bow_2560x1080.png
error: unable to write file docs/visual-audit/gear/before/06e_poses_staff_1920x1080.png
error: unable to write file docs/visual-audit/gear/before/06e_poses_staff_2560x1080.png
fatal: cannot create directory at 'docs/visual-audit/polish': No space left 
```

**test_near_miss** @ 1a44d5f3 (rc=-1, 0 s)
```
worktree: to write file docs/visual-audit/polish/after/x10_hub_map_1920x1080.png
error: unable to write file docs/visual-audit/polish/after/x10_hub_market_1920x1080.png
error: unable to write file docs/visual-audit/polish/after/x20_codex_1920x1080.png
error: unable to write file docs/visual-audit/polish/after/x21_notice_board_1920x1080.png
error: unable to write file docs/visual-audit/polish/after/x22_atlas_1920x1080.png
error: unable to write file docs/visual-audit/polish/after/x25_road_encounter_1920x1080.png
fatal: cannot create directory at 'docs/visual-audit/polish/before': No space left 
```

**test_throwing** @ 1a44d5f3 (rc=-1, 0 s)
```
worktree:  write file docs/visual-audit/polish/before/x10_hub_map_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x10_hub_market_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x20_codex_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x21_notice_board_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x22_atlas_1920x1080.png
error: unable to write file docs/visual-audit/polish/before/x25_road_encounter_1920x1080.png
fatal: cannot create directory at 'docs/visual-audit/slice-ws1': No space left 
```

**test_projectile_aim** @ 1a44d5f3 (rc=-1, 0 s)
```
worktree: Preparing worktree (detached HEAD 1a44d5f3dd)
error: unable to write file captures/showcase/villagers.png
error: unable to write file chronicle/build/gdx/chronicle.windows.template_debug.x86_64.dll
error: unable to write file chronicle/gdx/src/chronicle_gd.cpp
error: unable to write file chronicle/gdx/src/chronicle_gd.h
error: unable to write file chronicle/gdx/src/register_types.cpp
fatal: cannot create directory at 'chronicle/src': No space left on device

```

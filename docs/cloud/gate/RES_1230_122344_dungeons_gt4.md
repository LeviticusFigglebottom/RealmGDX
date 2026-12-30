# Result 1230_122344_dungeons_gt4 (part, 12:24 UTC, 7 to come)
- branch: claude/prod-dungeons-r29; run on 884fbabc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_slain_stay_down | - | RED (exit 1) | 3 | 0 | 1 | - | 884fbabc |

test_slain_stay_down, the failing lines:
```
SCRIPT ERROR: Parse Error: The member "plan" already exists in parent class SitePostsLive.
```

To come: test_site_composer, test_db_posts, test_delve_settings, test_last_procession, test_last_procession_live, test_db_bosses_unit, test_db_bots

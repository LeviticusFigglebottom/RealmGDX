# Result 1230_122344_dungeons_gt4 (part, 12:24 UTC, 5 to come)
- branch: claude/prod-dungeons-r29; run on 884fbabc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1

**Taken by GT4, 12:25 UTC: test_slain_stay_down, test_site_composer, test_delve_settings, test_db_bosses_unit, and the barrow road's seeds 11 and 12.** Free, whoever has a hand empty: the other four suites, seeds 13 and 14, and both preset_check runs.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_slain_stay_down | - | RED (exit 1) | 3 | 0 | 1 | - | 884fbabc |

test_slain_stay_down, the failing lines:
```
SCRIPT ERROR: Parse Error: The member "plan" already exists in parent class SitePostsLive.
```

To come: test_site_composer, test_delve_settings, test_db_bosses_unit, test_barrow_road seed 11, test_barrow_road seed 12

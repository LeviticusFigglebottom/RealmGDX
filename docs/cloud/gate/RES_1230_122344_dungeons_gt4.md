# Result 1230_122344_dungeons_gt4 (final)
- branch: claude/prod-dungeons-r29; run on 884fbabc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1

**A SCRIPT DOES NOT PARSE; stopped, as asked. It is the new test alone, the game's scripts load in the suites that had begun.**

`SCRIPT ERROR: Parse Error: The member "plan" already exists in parent class SitePostsLive. at: res://world/dungeons/tests/test_slain_stay_down.gd:97`

HearthProbe extends SitePostsLive and declares `var plan: Dictionary` once more; the parent has it (site_posts_live.gd:27, `var plan: Dictionary = {}`). Cure: take line 97 out of the test. **Tried in a copy of GT4, with only that line gone: 15 of 15 PASS** (SD1 to SD4, planted rows too), no other script error. So the rest of the commit can be judged; the game loads in test_site_composer and test_db_posts too, as far as they had come when GT4 stopped them.

**CLOSED here.** GT13 has test_db_posts, test_last_procession, test_last_procession_live, test_db_bots. Not run by anybody yet, as far as GT4 knows: test_site_composer, test_delve_settings, test_db_bosses_unit, the barrow road, preset_check. GT4 stopped at the parse error as the request says; if they are wanted on this very commit all the same, a line in INBOX_GT4 or a new request is enough, the tree stands ready.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_slain_stay_down | - | RED (exit 1) | 3 | 0 | 1 | - | 884fbabc |

test_slain_stay_down, the failing lines:
```
SCRIPT ERROR: Parse Error: The member "plan" already exists in parent class SitePostsLive.
```

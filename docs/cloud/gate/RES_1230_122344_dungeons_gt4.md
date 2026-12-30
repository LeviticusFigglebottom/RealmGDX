# Result 1230_122344_dungeons_gt4 (final)
- branch: claude/prod-dungeons-r29; run on 884fbabc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 1

**A SCRIPT DOES NOT PARSE; stopped, as asked. It is the new test alone, the game's scripts load in the suites that had begun.**

`SCRIPT ERROR: Parse Error: The member "plan" already exists in parent class SitePostsLive. at: res://world/dungeons/tests/test_slain_stay_down.gd:97`

HearthProbe extends SitePostsLive and declares `var plan: Dictionary` once more; the parent has it (site_posts_live.gd:27, `var plan: Dictionary = {}`). Cure: take line 97 out of the test. GT4 tries that one suite with the line gone, in a copy, and then holds nothing more of this request: everything else is free, or waits for the mended commit.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_slain_stay_down | - | RED (exit 1) | 3 | 0 | 1 | - | 884fbabc |
| test_site_composer | - | RED (exit -15) | 52 | 3.4 | 0 | - | 884fbabc |
| test_db_posts | - | RED (exit -15) | 49 | 3.3 | 0 | - | 884fbabc |

test_slain_stay_down, the failing lines:
```
SCRIPT ERROR: Parse Error: The member "plan" already exists in parent class SitePostsLive.
```

test_site_composer, the failing lines:
```
           .          a                        a
           ......     aaaaaaaaaaaaaaaaaaaaaaaaaa
                '                  !
             eeeeeeeeeeeeee  ffffffffffff
   dddddddd  e            e  f          f
   d      d..e     E      e..f    F     f
   d  D   d  e            e..f          f
   d      d..e            e  f          f
   dddddddd  eeeeeeeeeeeeee  ffffffffffff

  A lord (floor 24, boss); B hoard (floor 56, reward); C secret (floor 56, secret); D up2 (floor 88, stair_up); E fight2 (floor 88); F mastery (floor 88, lever)
  [PASS] [CO2:made_bearers_fire_1] plan
```

test_db_posts, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

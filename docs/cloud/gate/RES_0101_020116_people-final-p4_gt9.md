# Result 0101_020116_people-final-p4_gt9 (part, 7 to come, by GT9)
- branch: claude/prod-people-p4-join @ c21eafd4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 7 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 1

**Taken by GT9, 02:05 UTC: test_talk_scenes, test_talk_named, test_look_choices, test_w_watch_comes, test_orientation_live, test_ws3_talk, test_town_givers, test_life_regard, test_flagon_first_minute.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_scenes | c21eafd4 | pass | 199 | 6.6 | 0 |
| test_ws3_talk | c21eafd4 | **FAIL** rc=99 | 46 | 3.5 | 2 |

**test_ws3_talk** @ c21eafd4 (rc=99, 46 s)
```
SCRIPT ERROR: Invalid access to property or key 'session' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'session' on a base object of type 'Nil'.
```

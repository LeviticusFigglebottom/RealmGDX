# Result 0101_045911_people-ready-p4_gt4 (part, 05:17 UTC, 3 to come)
- branch: claude/prod-people-p4-join; run on c624268b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**test_talk_menu on c624268b: one red row so far (the run is not over), MU21's first, its fourth part:** `["town!"]` where `["deed_consequence"]` is wanted. **By the code it is the suite's order, not the game's:** part three says a line of the kind `town` with `his`, so `_first_words` marks `said[who][HIS]` (talk_menu.gd:487); part four then finds that mark, and a `deed_consequence` counts as HIS only while there is none (line 446), so the fresh news of the granary goes before it. The suite clears `kept` between the parts but not `said`. To mend (test_talk_menu.gd:380): `talk.menus()._of(int(ctx["slot"]))["said"].erase(<who>)` there too, or ask part four before part three. Read from the code, not run. test_every_script_loads is green.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 252 | 3.5 | 0 | - | c624268b |

To come: test_talk_menu, test_talk_scenes, test_fallen_ruler_told

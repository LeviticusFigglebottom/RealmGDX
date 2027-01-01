# Result 0101_055407_people-ready4-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on fa30e14e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_fallen_ruler_told on fa30e14e: 8 of 9. The row that was red is green now (FR04 [2, 2]); the new one is red:** "whoever has a matter of their own can be asked as soon as he has put it off", Marta Quillfeather after `scene:row:later`. By the code: in the next talk a scene stands again (`_there_is_a_question` returns false without its print only when `last_response.scene` is set). Marta has two matters in the first evening, what is on her slate (pay, later, refuse, how) and Wilkin, so after the first is put off the second stands there, or the first once more; the log does not say which. Two ways: let `_put_off` go on until a talk opens without a scene (three times at most) and print the scene's name; or, if she asks about the SAME matter again the same day after "later", that is the game's and worth a look. test_every_script_loads is green.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 239 | 3.5 | 0 | - | fa30e14e |
| test_fallen_ruler_told | - | RED (exit 1) | 301 | 5.1 | 0 | - | fa30e14e |

test_fallen_ruler_told, the failing lines:
```
CHECK FAIL FR04 whoever has a matter of their own can be asked as soon as he has put it off ["Marta Quillfeather", "scene:row:later", false]
```

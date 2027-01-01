# Result 0101_055407_people-ready4-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on fa30e14e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 239 | 3.5 | 0 | - | fa30e14e |
| test_fallen_ruler_told | - | RED (exit 1) | 301 | 5.1 | 0 | - | fa30e14e |

test_fallen_ruler_told, the failing lines:
```
CHECK FAIL FR04 whoever has a matter of their own can be asked as soon as he has put it off ["Marta Quillfeather", "scene:row:later", false]
```

# Result 0101_093517_people-p5-c_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-people-p5 @ 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 09:40 UTC: test_talk_menu, test_talk_scenes, test_talk_stakes, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_menu | 5c9bd12e | pass | 498 | 6.4 | 0 |
| test_talk_scenes | 5c9bd12e | **FAIL** rc=1 | 167 | 6.2 | 0 |

**test_talk_scenes** @ 5c9bd12e (rc=1, 167 s)
```
  [FAIL] TS15 :: she calls him over once; put by, she opens no talk by herself, after a load neither -- [2, 1, 1]
TALK SCENES: FAIL (38 checks, 1 failed)
```

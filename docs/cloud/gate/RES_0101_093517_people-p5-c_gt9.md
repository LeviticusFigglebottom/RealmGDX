# Result 0101_093517_people-p5-c_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-people-p5 @ 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 09:40 UTC: test_talk_menu, test_talk_scenes, test_talk_stakes, test_every_script_loads.** What is not named here is free.

**test_talk_scenes TS15, [2, 1, 1] where [1, 0, 0] is wanted: one too many each time, so most likely the test's own count.** The row is new in this join. `ts.first_keys(0)` reads the shipped scenes too, and `data/quests/talks/example.json` has the owner "example" and speaks first, as the test's own stand-in does. The caller herself goes from one to none, as she should. A copy of the test that asks `first_keys(0).has("caller")` runs next on this same commit (test_talk_scenes_gt9); its answer comes here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_menu | 5c9bd12e | pass | 498 | 6.4 | 0 |
| test_talk_scenes | 5c9bd12e | **FAIL** rc=1 | 167 | 6.2 | 0 |
| test_talk_stakes | 5c9bd12e | pass | 116 | 5.0 | 0 |

**test_talk_scenes** @ 5c9bd12e (rc=1, 167 s)
```
  [FAIL] TS15 :: she calls him over once; put by, she opens no talk by herself, after a load neither -- [2, 1, 1]
TALK SCENES: FAIL (38 checks, 1 failed)
```

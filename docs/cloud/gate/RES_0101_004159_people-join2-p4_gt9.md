# Result 0101_004159_people-join2-p4_gt9 (part, 5 to come, by GT9)
- branch: claude/prod-people-p4-join @ 81029ceb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT9, 00:44 UTC: test_talk_scenes, test_first_evening_hall, test_orientation_live, test_to_the_crag, test_hurt_on_the_way, test_talk_menu, test_talk_stakes, test_talk_stays.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_scenes | 81029ceb | pass | 126 | 6.2 | 0 |
| test_first_evening_hall | 81029ceb | pass | 309 | 5.5 | 0 |
| test_orientation_live | 81029ceb | **FAIL** rc=99 | 267 | 5.1 | 1 |

**test_orientation_live** @ 81029ceb (rc=99, 267 s)
```
SCRIPT ERROR: Cannot call method 'get_script_constant_map' on a null value.
```

# Result 0101_012747_quests-yg_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-p4 @ 533e9022; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 01:34 UTC: test_orientation_card_moves_on, test_own_past, test_first_look, test_first_half, test_talk_scenes, test_every_script_loads.** What is not named here is free.

**test_first_half: 9 of 10.** The tenth (seed 7) is not beaten, he is "stuck": after one second he stands at (8179.9, 2.5, 10.6) below the way down and does not get on, unhurt. All ten are the "open" form here, the barrow without DUNGEONS' refuge; joined with DUNGEONS (844c820b, 5bfa954e, form "door") the suite was ten of ten. So it matters only for a build without that branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_card_moves_on | 533e9022 | pass | 181 | 4.8 | 0 |
| test_own_past | 533e9022 | pass | 666 | 5.2 | 0 |
| test_first_look | 533e9022 | pass | 148 | 5.0 | 0 |
| test_first_half [--fixed-fps 60] | 533e9022 | **FAIL** rc=1 | 841 | 5.5 | 0 |
| test_talk_scenes | 533e9022 | pass | 163 | 5.9 | 0 |
| test_every_script_loads | 533e9022 | pass | 134 | 3.5 | 0 |

**test_first_half [--fixed-fps 60]** @ 533e9022 (rc=1, 841 s)
```
TEST first_half FAIL (9 of 10 told, 0 fell)
```

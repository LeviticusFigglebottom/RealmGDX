# RES 1231_220901_quests-ii_gt7 (FINAL)
- **FINAL**, GT7, 2026-12-31 22:23 UTC. claude/prod-quests-p4 a741b1bf1. **Taken by GT7, 22:13 UTC: test_to_the_crag, test_talk_scenes.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_talk_scenes` rc 1, 127 s, 0 SCRIPT ERROR, peak 6014 MB, 1 beside at start
    - [FAIL] TS6 :: Escape leaves at once, and it goes on where it stood -- [false, "You came back. Will you look for him?", ["how_long_sure", "weather", "night", "pay", "yes", "later"]]
    - TALK SCENES: FAIL (30 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_to_the_crag | a741b1bf1 | pass | 251 | 5.4 | 0 |

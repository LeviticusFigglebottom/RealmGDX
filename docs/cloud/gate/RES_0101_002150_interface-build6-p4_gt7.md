# RES 0101_002150_interface-build6-p4_gt7
- **in work, 4 to go**, GT7, 2027-01-01 01:27 UTC. claude/prod-interface-build c46dc4d61. **Taken by GT7, 00:35 UTC: test_quests_integrated, test_map_country, test_every_place_page, test_map_truth, test_mouse_every_page.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_quests_integrated` rc 1, 60 s, 0 SCRIPT ERROR, peak 3226 MB, 1 beside at start
    - [FAIL] [INT-SAV] SaveGame Format-3 .rlmsav direct round-trip: Chronicle + PLYR + QDIR + >9e15 int64 + Book + exact Variant equality
    - [FAIL] [INT-SAV] GameSession Format-3 save/load with Chronicle + NoticeFeed + PLYR(PlayerQuestLog) + QDIR(QuestDirector + DensityDirector) bit-identical across 2 slots
    - INTEGRATED QUESTS SUITE: FAIL (62/64 passed, failed=2, 27958 ms)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet

# RES 0101_002150_interface-build6-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:12 UTC. claude/prod-interface-build c46dc4d61. **Taken by GT7, 00:35 UTC: test_quests_integrated, test_map_country, test_every_place_page, test_map_truth, test_mouse_every_page.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_quests_integrated INT-SAV, two rows: a loaded journal does not hash as the one that was saved. Nothing of the player's is lost.** `PlayerQuestLog` reads a slot back with `"hinted": {}` always (line 742), while `ensure_slot` (line 60) makes a slot without that key, and `slot_hash` is taken over the whole slot. It came with fc997945c ("What is said once in a journey ..."); the newest build commit 44b075da4 has the same code. Mend, one line in `ensure_slot`: `"hinted": {},`. **A copy of 44b075da4 with that line: 64 of 64 green;** plain fab4e31a8 is 64 of 64 too (01:30 UTC).
**test_map_country: CM16 (both rows) is red on plain fab4e31a8 with the same numbers, so old. CM13 is new on this branch:** at the first opening the column of words does not stand at the beginning of the chosen place ([false, 350]; on the base [true, 506]); the three openings after it do.

## Red
- `test_quests_integrated` rc 1, 60 s, 0 SCRIPT ERROR, peak 3226 MB, 1 beside at start
    - [FAIL] [INT-SAV] SaveGame Format-3 .rlmsav direct round-trip: Chronicle + PLYR + QDIR + >9e15 int64 + Book + exact Variant equality
    - [FAIL] [INT-SAV] GameSession Format-3 save/load with Chronicle + NoticeFeed + PLYR(PlayerQuestLog) + QDIR(QuestDirector + DensityDirector) bit-identical across 2 slots
    - INTEGRATED QUESTS SUITE: FAIL (62/64 passed, failed=2, 27958 ms)
    - base fab4e31a8: green 66 s
- `test_map_country` rc 1, 259 s, 0 SCRIPT ERROR, peak 5294 MB, 1 beside at start
    - CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
    - CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times
    - CHECK FAIL CM13: the column stands at the beginning of the chosen place, at both text sizes and written anew [[false, 350], [true, 530], [true, 461], [true, 461]]
    - TEST map_country FAIL (73 checks, 3 failed)
    - base fab4e31a8: RED too (rc 1): CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]] // CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times // TEST map_country FAIL (73 checks, 2 failed) 285 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_place_page | c46dc4d61 | pass | 243 | 4.9 | 0 |
| test_quests_integrated -- mended copy of 44b075da4, hinted in ensure_slot | 44b075da4 | pass | 70 | 3.2 | 0 |
| test_map_truth | c46dc4d61 | pass | 229 | 5.0 | 0 |
| test_mouse_every_page | c46dc4d61 | pass | 577 | 5.0 | 0 |

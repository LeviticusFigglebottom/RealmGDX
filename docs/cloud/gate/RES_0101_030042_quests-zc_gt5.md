# Result 0101_030042_quests-zc_gt5 (FINAL, 04:20 UTC, by GT5; 5 of 4)
- taken by GT5, 2027-01-01 03:13 UTC
- branch: claude/prod-quests-p4 @ 6c633770; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_guided_road_laws | PASS | 54 | 3.3 | 0 | 0 |
| test_key_as_told | PASS | 578 | 4.9 | 0 | 1 |
| test_bout_and_guard | **red** (exit 1) | 355 | 4.8 | 0 | 1 |
| test_valley_life | PASS | 305 | 4.4 | 0 | 2 |
| test_bout_and_guard_key_asks_for_the_bout_as_before | PASS | 257 | 4.8 | 0 | 1 |



### test_bout_and_guard: failing lines
```
  [FAIL] [BT1] he asks for the bout with the interact key
  [FAIL] [BT4] all through the bout no words for the key, and the key does nothing (0 frames with words)
  [FAIL] [BT4] planted, the old way: "[@interact] Talk to Ser Aldric" stands there
  [FAIL] [BT1] standing still he loses it after 90 s
  [FAIL] [BT1] the bout is over with him on the ground (Aldric: idle)
  [FAIL] [BT1] no prompt on the screen while he lies there (standing it were: [@interact] Talk to Ser Aldric; 1.7 m off)
  [FAIL] [BT1] no new bout can be asked for from the ground, and his blade hangs
  [FAIL] [BT1] Aldric steps back from him, 2.3 m to 1.5
  [FAIL] [BT1] and up again beside him he reads it ()
  [FAIL] [BT4] a foe awake behind a wall is no fight
  [FAIL] [BT4] an old journey: with a foe two metres behind him the Flagon's door is no less a door ()
  [FAIL] [BT4] a new journey: with the foe at his back he walks in through the open door (1.7 m past it)
  [FAIL] [BT4] a foe at him and a boss across the hall silence the key, a foe far off does not, and gone it speaks again ({ "foe 3 m": ["bout", true], "boss 3 m": ["bout", true], "foe 9 m": ["bout", true], "boss 9 m": ["bout", true] })
  [FAIL] [BT4] out of a fight the key is anybody's
  [FAIL] [BT1] and his blade and shield still hang
  [FAIL] [BT2] a cut at him starts no bout and does him no harm (landed)
  [FAIL] [BT2] the third is an assault the watch hears of (none)
  [FAIL] [BT2] and a watchman takes the warrant after 1440 minutes of the valley's day (nobody)
SUMMARY: 24/42 PASS, 18 FAIL
```

## Notes
- **test_bout_and_guard, 15 rows red from one cause, and it is this commit's purpose:** 6c633770 makes E beside Ser Aldric his talk, with the bout as a row of it. The test still asks for the bout by that key (line 95), so none begins, and the rows after it fall with it. The suite has to take the row aldric_bout first. To see whether the bout itself is sound, a copy runs with LivingValley.planted_bout_first = true (the key as before). test_key_as_told and test_guided_road_laws are green.
- superseded by 0101_033302_quests-zg (5c5c8a38, GT3).
- test_bout_and_guard with the key as before: **green, all rows. So the bout itself is sound on 6c633770;** only the suite's way to ask for it is old. valley_life is green; overhaul_p6b_live_combat is GT3's in zg.

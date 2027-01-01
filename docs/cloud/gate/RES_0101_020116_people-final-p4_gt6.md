# Result 0101_020116_people-final-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ c21eafd4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_keys, test_evening_by_mouse, test_first_evening_hall, test_talk_stays, test_valley_memory_journey, test_n_rv_words_e2e, 02:02 UTC. **What is not named here is free.**

**test_first_evening_keys: 14 of 15, and the red row is the test's, not the game's.** FE7 "in again" [false, false, false]: after F9 Captain Torwald Reed of the watch stops him on the way to the door (the price on his head), the card opens, the test's walk ends and he never gets in. The same as on e62a2598 (0101_012418); 515a8104 without it was 15 of 15. FE2 (no old card) and FE3 (one place for the lens) are green. The test should answer the captain, or close the card and walk on, before it goes in.

test_talk_stays: superseded by 0101_021259_people-stays-p4; not GT6's there.

**test_n_rv_words_e2e: 17 of 18 on c21eafd4.** GOSSIP, "walking up to a resident and pressing E opens the talk": in eight tries he never comes near anybody ("keys stuck 18.9 m short", 22.2 m, 13.6 m). That looks like a page or card that holds every key, as the first line's "Go on" card does (RES_0101_013204_t-player-nights-p4_gt6); the log does not name it, so this is not proved. Green on T's eb1142ca (GT10). It runs again on PEOPLE's newest, with REALM_ROOMS=2, in 0101_012802.

test_valley_memory_journey: 10 of 11, only the old MJ3, red in four earlier runs as well.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | c21eafd4 | **FAIL** rc=1 | 253 | 6.5 | 0 |
| test_evening_by_mouse | c21eafd4 | pass | 331 | 5.6 | 0 |
| test_first_evening_hall | c21eafd4 | pass | 279 | 5.6 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | c21eafd4 | **FAIL** rc=1 | 307 | 5.3 | 0 |
| test_n_rv_words_e2e | c21eafd4 | **FAIL** rc=1 | 638 | 5.2 | 0 |

**test_first_evening_keys** @ c21eafd4 (rc=1, 253 s)
```
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```

**test_valley_memory_journey [--fixed-fps 60]** @ c21eafd4 (rc=1, 307 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```

**test_n_rv_words_e2e** @ c21eafd4 (rc=1, 638 s)
```
  [FAIL] GOSSIP :: walking up to a resident and pressing E opens the talk -- with ''
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

# Result 1225_161915_perf-near-pair_gt5 (final, 20:23 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-25 18:19 UTC, whole; base first, then near, each with nothing beside it (so the load is the same)
- claude/cloud-z-batch9 @ 8858bd92; claude/prod-perf-near @ 7c43889a; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_key_as_told_country_base | **red** (exit 1) | 395 | 5.3 | 0 | 1 |
| test_key_as_told_country_near | **red** (exit 1) | 337 | 5.0 | 0 | 1 |
| test_key_as_told_country_base_again | **red** (exit 1) | 404 | 5.1 | 0 | 1 |
| test_key_as_told_country_near_again | **red** (exit 1) | 398 | 4.9 | 0 | 1 |





### test_key_as_told_country_base: every row
```
  [PASS] [KC0] the valley stands with the country on
  [PASS] [KC1] 52 places, nests and lookouts have words  [without: []]
  [FAIL] [KC2] where the HUD is empty E changes nothing (55 such spots)  [0 bad: ]
  [PASS] [KC3] at the words E does something, for each kind  [{ "stall": true, "bed": true, "resident": true, "mouth": true, "wild": true } | { "Speak with Yvain of Wilorias": true, "Speak with Emeric of Zanormere": true, "Speak with Groa Leifung": true, "Talk to Thora of Ulenbrook": true, "Talk to Tora Asking": true, "Take a room at The Evunric House": true, "Go down into Cuthwin\'s Hall\nFresh claw marks gouged in the arch, tracks in the dirt going in, none coming out: a haunted manor; a hold, two levels down: under the half hour; a stern test for you": true, "Enter The Old Shrine of Belorgard": true, "Walk among the standing stones": true }]
  [PASS] [KC3b] in a site's level the HUD names the way out and E takes it  [Climb back up]
  [PASS] [KC4] PLANTED FAULT: a card with no words, and a place without any, are caught  [1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false -> 1039140 min, 120 copper, 0 nights, window true, talk false, mounted false, below false]
```

### test_key_as_told_country_base: failing lines
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (55 such spots)  [0 bad: ]
```

### test_key_as_told_country_near: every row
```
  [PASS] [KC0] the valley stands with the country on
  [PASS] [KC1] 52 places, nests and lookouts have words  [without: []]
  [FAIL] [KC2] where the HUD is empty E changes nothing (44 such spots)  [0 bad: ]
  [PASS] [KC3] at the words E does something, for each kind  [{ "stall": true, "bed": true, "resident": true, "mouth": true, "wild": true } | { "Speak with Yvain of Wilorias": true, "Speak with Emeric of Zanormere": true, "Speak with Groa Leifung": true, "Talk to Thora of Ulenbrook": true, "Talk to Tora Asking": true, "Take a room at The Evunric House": true, "Go down into Cuthwin\'s Hall\nFresh claw marks gouged in the arch, tracks in the dirt going in, none coming out: a haunted manor; a hold, two levels down: under the half hour; a stern test for you": true, "Enter The Old Shrine of Belorgard": true, "Walk among the standing stones": true }]
  [PASS] [KC3b] in a site's level the HUD names the way out and E takes it  [Climb back up]
  [PASS] [KC4] PLANTED FAULT: a card with no words, and a place without any, are caught  [1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false -> 1039140 min, 120 copper, 0 nights, window true, talk false, mounted false, below false]
```

### test_key_as_told_country_near: failing lines
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (44 such spots)  [0 bad: ]
```

### test_key_as_told_country_base_again: 6 lines
```
  [PASS] [KC0] the valley stands with the country on
  [PASS] [KC1] 52 places, nests and lookouts have words  [without: []]
  [FAIL] [KC2] where the HUD is empty E changes nothing (55 such spots)  [0 bad: ]
  [PASS] [KC3] at the words E does something, for each kind  [{ "stall": true, "bed": true, "resident": true, "mouth": true, "wild": true } | { "Speak with Yvain of Wilorias": true, "Speak with Odo of Fenilbrook": true, "Speak with Groa Leifung": true, "Talk to Thora of Ulenbrook": true, "Talk to Tora Asking": true, "Take a room at The Evunric House": true, "Go down into Cuthwin\'s Hall\nFresh claw marks gouged in the arch, tracks in the dirt going in, none coming out: a haunted manor; a hold, two levels down: under the half hour; a stern test for you": true, "Enter The Old Shrine of Belorgard": true, "Walk among the standing stones": true }]
  [PASS] [KC3b] in a site's level the HUD names the way out and E takes it  [Climb back up]
  [PASS] [KC4] PLANTED FAULT: a card with no words, and a place without any, are caught  [1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false -> 1039140 min, 120 copper, 0 nights, window true, talk false, mounted false, below false]
```

### test_key_as_told_country_base_again: failing lines
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (55 such spots)  [0 bad: ]
```

### test_key_as_told_country_near_again: 6 lines
```
  [PASS] [KC0] the valley stands with the country on
  [PASS] [KC1] 52 places, nests and lookouts have words  [without: []]
  [FAIL] [KC2] where the HUD is empty E changes nothing (48 such spots)  [0 bad: ]
  [PASS] [KC3] at the words E does something, for each kind  [{ "stall": true, "bed": true, "resident": true, "mouth": true, "wild": true } | { "Speak with Yvain of Wilorias": true, "Speak with Emeric of Zanormere": true, "Speak with Groa Leifung": true, "Talk to Thora of Ulenbrook": true, "Talk to Tora Asking": true, "Take a room at The Evunric House": true, "Go down into Cuthwin\'s Hall\nFresh claw marks gouged in the arch, tracks in the dirt going in, none coming out: a haunted manor; a hold, two levels down: under the half hour; a stern test for you": true, "Enter The Old Shrine of Belorgard": true, "Walk among the standing stones": true }]
  [PASS] [KC3b] in a site's level the HUD names the way out and E takes it  [Climb back up]
  [PASS] [KC4] PLANTED FAULT: a card with no words, and a place without any, are caught  [1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false -> 1039140 min, 120 copper, 0 nights, window true, talk false, mounted false, below false]
```

### test_key_as_told_country_near_again: failing lines
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (48 such spots)  [0 bad: ]
```

## Notes
- Base 55 empty spots, near 44, both 0 bad, every other row passes on both, each alone on this machine. With GT4's 50 (base) and GT9's 35 (near) the two ranges do not touch, but one commit alone moves by 5 to 9 from run to run (it depends on who stands where), so two runs each do not settle it. Neither reaches the row's 'more than 60': that limit fails the base as well, so the red row itself is NOT your branch. I run both once more at the end of my queue to see whether the lower count of near stays.
- Base once more: again exactly 55. On this machine the count repeats, so the 5 more than GT4's 50 is the machine or the older batch 9, not chance. Near's second run is on now.
- The answer. Four runs on one machine, each alone: base 55 and 55, near 44 and 48, never a bad spot. So near does have fewer empty spots, by about 7 to 11, and that is the branch and not the runner: at some places the HUD now has words where it had none. Whether those words are right the test does not say; it only says no key press there did something unannounced. The row's red ('more than 60') is on both.

# Result 0101_025802_t-player3-more-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-t-as-player-p4 @ 8e61c48b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 02:55 UTC: test_n_fix_barrel_dog, test_n_time_e2e, test_first_ten_minutes.** What is not named here is free.
test_n_family_e2e: superseded by 0101_030100_t-player4-sorted-p4 (b11d5bbb), where GT9 runs it.

**test_n_fix_barrel_dog: green with REALM_TEST_AS_BEFORE=1; the two reds are the test's, the game keeps its word.** Coming to the stray cat from the new hall's door he meets Hilda Brennick first: the HUD says "Ask Hilda Brennick to join you" and E opens the card "Hilda Brennick", so HUD and card agree, which is what the row asks. Only the suite's own table `_card_for_prompt` does not know that prompt. Teach it the row, or come from a side where nobody stands. Barrel and dice are green.

**test_n_time_e2e TM07:** after the night E at the Flagon opens no card at all (card []), where the row wants a card without "sleep" on it. No second room is let, no time passes: what the row guards holds. TM06, the night itself, is green. With REALM_TEST_AS_BEFORE=1 the suite is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_fix_barrel_dog | 8e61c48b | **FAIL** rc=2 | 219 | 5.2 | 0 |
| test_n_time_e2e | 8e61c48b | **FAIL** rc=1 | 245 | 5.1 | 0 |
| test_first_ten_minutes | 8e61c48b | pass | 443 | 6.3 | 0 |
| test_n_fix_barrel_dog (AS_BEFORE=1) | 8e61c48b | pass | 161 | 4.8 | 0 |
| test_n_time_e2e (AS_BEFORE=1) | 8e61c48b | pass | 245 | 5.3 | 0 |

**test_n_fix_barrel_dog** @ 8e61c48b (rc=2, 219 s)
```
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (1): the card is the one the HUD named, no time passes -- HUD '[@interact] Ask Hilda Brennick to join you' card 'Hilda Brennick' clock +1
  [FAIL] AGREE :: arriving at the stray cat and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '[@interact] Ask Hilda Brennick to join you' card 'Hilda Brennick' clock +0
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_n_time_e2e** @ 8e61c48b (rc=1, 245 s)
```
  [FAIL] TM07 :: at d1997 07:02 after the night no room is let (one sleep a night) -- card [], clock +0
```

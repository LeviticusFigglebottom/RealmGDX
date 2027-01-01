# Result 0101_025802_t-player3-more-p4_gt9 (part, 2 to come, by GT9)
- branch: claude/cloud-t-as-player-p4 @ 8e61c48b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 02:55 UTC: test_n_fix_barrel_dog, test_n_time_e2e, test_first_ten_minutes.** What is not named here is free.
test_n_family_e2e: superseded by 0101_030100_t-player4-sorted-p4 (b11d5bbb), where GT9 runs it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_fix_barrel_dog | 8e61c48b | **FAIL** rc=2 | 219 | 5.2 | 0 |
| test_n_time_e2e | 8e61c48b | **FAIL** rc=1 | 245 | 5.1 | 0 |
| test_n_fix_barrel_dog (AS_BEFORE=1) | 8e61c48b | pass | 161 | 4.8 | 0 |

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

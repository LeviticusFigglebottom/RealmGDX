# Result 1223_061124_dungeons (final, by GT6)
- branch: claude/prod-hoard-call @ 507462ce; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **11 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_barrow_end, test_barrow_end -- plant=asleep, test_hoard_wakes, test_hoard_wakes -- plant=asleep, test_creature_voices

The plant asleep of test_barrow_end is caught as wanted (BE9); its plain run and test_hoard_wakes are green; op_lint, lambda_lint and theme_lint are green.
asleep of test_hoard_wakes is caught too (HW2, HW3, HW4, HW6). **All asked for is green; both reds below are plants.**

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| lambda_lint | pass | 6 | 0 |
| theme_lint check | pass | 6 | 0 |
| op_lint | pass | 64 | 0 |
| test_barrow_end | pass | 92 | 0 |
| test_barrow_end -- plant=asleep | **FAIL** rc=1 | 98 | 0 |
| test_hoard_wakes | pass | 98 | 0 |
| test_hoard_wakes -- plant=asleep | **FAIL** rc=1 | 116 | 0 |
| test_audio_pack_146 | pass | 2 | 0 |
| test_creature_voices | pass | 54 | 0 |
| test_audio_bank | pass | 4 | 0 |
| test_soundscape_integrated | pass | 6 | 0 |
| test_audio_buses | pass | 24 | 0 |
| test_world_audio_bridge | pass | 26 | 0 |

**test_barrow_end -- plant=asleep** (rc=1, 98 s)
```
  [FAIL] BE9 opened: heard [], he rises: false; opened again: 0 more
SUMMARY test_barrow_end: 10 passed, 1 failed
```

**test_hoard_wakes -- plant=asleep** (rc=1, 116 s)
```
  [FAIL] HW2 opened: heard [] at once, he turned after -1.00 s, was up after -1.00 s, a blow before that: false
  [FAIL] HW3 not twice (, barrow_skeleton_1), not the dead (), not from too far ()
  [FAIL] HW4 loaded as he rose: barrow_skeleton_1 up after -1.00 s, 0 new sounds
  [FAIL] HW6 reward:1 in slot 1 (L0R04): opened true, woke []; opened again false, 0 more
SUMMARY: 2 passed, 4 failed
```


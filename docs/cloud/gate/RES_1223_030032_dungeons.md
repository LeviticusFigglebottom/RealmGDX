# Result 1223_030032_dungeons (final, 03:05 UTC, by GT3; 2 of 2)
- branch: claude/prod-hoard-wakes @ c13528a6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_hoard_wakes | PASS | 101 | 2.9 |
| test_hoard_wakes+asleep | **red** | 101 | 3.0 |

test_hoard_wakes+asleep:
```
[FAIL] HW2 opened: heard [] at once, he turned after -1.00 s, was up after -1.00 s, a blow before that: false
[FAIL] HW3 not twice (, barrow_skeleton_1), not the dead (), not from too far ()
[FAIL] HW4 loaded as he rose: barrow_skeleton_1 up after -1.00 s, 0 new sounds
[FAIL] HW6 reward:0 in slot 1 (L0R03): opened true, woke []; opened again false, 0 more
```

## Notes
- **Without the plant 6 of 6 green.** With plant=asleep HW1 is green, HW2 and HW6 are red as asked; HW3 and HW4 fall with them.
- On 453caf97 a second run gave the same reds (HW1 to HW3); c13528a6 cures them. The other nine suites run on 453caf97 and go into RES_1223_025439_dungeons.md.
```
[PASS] HW1 barrow_skeleton_1 sleeps, the hero 8.6 m off behind a wall (3 s)
[PASS] HW2 opened: heard ["barrow_skeleton_1"] at once, he turned after 0.77 s, was up after 2.03 s, a blow before that: false
[PASS] HW3 not twice (, ), not the dead (), not from too far ()
[PASS] HW4 loaded as he rose: barrow_skeleton_1 up after 0.10 s, 0 new sounds 
[PASS] HW5 struck in the pause he is up at once
[PASS] HW6 reward:0 in slot 1 (L0R03): opened true, woke ["site_0/L0R03/bone_cult#0"]; opened again false, 0 more
SUMMARY: 6 passed, 0 failed
```

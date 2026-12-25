# Result 1225_165552_dungeons_gt5 (final, 17:51 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-25 16:58 UTC
- branch: claude/cloud-z-batch9 @ 8858bd92; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_site_puzzles_by_hand_s5_ | **red** (exit 1) | 2650 | 4.2 | 0 | 0 |
| test_site_puzzles_by_hand_s6_ | **red** (exit 1) | 2676 | 4.1 | 0 | 0 |
| test_site_puzzles_by_hand_s7_ | **red** (exit 1) | 2908 | 4.3 | 0 | 0 |



### test_site_puzzles_by_hand_s5_: 0 lines
```

```

### test_site_puzzles_by_hand_s5_: failing lines
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

### test_site_puzzles_by_hand_s6_: 0 lines
```

```

### test_site_puzzles_by_hand_s6_: failing lines
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

### test_site_puzzles_by_hand_s7_: 0 lines
```

```

### test_site_puzzles_by_hand_s7_: failing lines
```
  [FAIL] PH1 9825 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

## Notes
- The answer for s5_ and s6_: NOTHING is shut for good to who plays with the keys. All 24 places (12 and 12) are played to their end, no 'ended stuck' line in either log; the only red row is the known PH1 s3_site_12 plate4, which does not count. s7_: 11 of 12 ended the same way so far, the last is being played.
- s7_ is in: all 12 played to their end too, no 'ended stuck' line. So for s5_, s6_ and s7_ together: 36 of 36 places can be finished with the keys; the one red row in each is the known plate4.

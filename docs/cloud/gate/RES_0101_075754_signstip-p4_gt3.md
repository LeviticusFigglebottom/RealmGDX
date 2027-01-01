# Result 0101_075754_signstip-p4_gt3 (FINAL, 08:27 UTC, by GT3)
- branch: claude/cloud-qa-p4e @ a4116080d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL: test_troll_signs on a4116080da is red in TS4 alone, in two runs of two and with the same figure:** "The roof over it comes loose!" stands 0.03 s (14 of 15 green). So it is on the tip and not by chance.
```
[FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s"]
```

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_troll_signs | **red** | 196 | 4.0 | 1 |
| test_troll_signs.again | **red** | 187 | 4.0 | 1 |

test_troll_signs:
```
  [FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s"]
SUMMARY: 14/15 PASS, 1 FAIL
```

test_troll_signs.again:
```
  [FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s"]
SUMMARY: 14/15 PASS, 1 FAIL
```

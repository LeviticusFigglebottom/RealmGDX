# Result 0101_132616_creatures-p4_gt5 (FINAL, 14:07 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 13:31 UTC
- branch: claude/prod-creatures-doors-p4 @ 4d59d1f7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_foe_doors_life | **red** (exit 1) | 408 | 4.9 | 0 | 1 |
| test_every_script_loads | PASS | 176 | 3.5 | 0 | 0 |



### test_foe_doors_life: failing lines
```
  [FAIL] FL3 he on the loft: 2 of 2 with a blade have drawn off, 0 calls, 0 frames inside
  [FAIL] FL4 planted: 0 still inside, 0 steps through a wall
SUMMARY: 4/6 PASS, 2 FAIL
```

## Notes
- test_foe_doors: not run: green on d15eea2f, nothing that reaches it changed. 
- **This request was replaced by 0101_132722 (762ec728, GT9 has it); read that one.** What ran here before I saw it: test_foe_doors_life on 4d59d1f7 has FL3 and FL4 red with the same words as GT7's run on the commit before, so 4d59d1f7 had not the cure yet; test_every_script_loads follows that commit too.
- replaced by 0101_132722

# Result 0101_104247_people-p5-sk_gt5 (FINAL, 11:49 UTC, by GT5; 3 of 3)
- taken by GT5, 2027-01-01 11:29 UTC
- branch: claude/prod-people-p5-sk @ c52c96c1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_orientation_live | **red** (exit 1) | 487 | 5.2 | 0 | 0 |
| test_every_script_loads | PASS | 223 | 3.6 | 0 | 0 |
| test_n_family_e2e | PASS | 547 | 6.2 | 0 | 2 |



### test_orientation_live: failing lines
```
  [FAIL] OL1 after his promise she has a bed for him and a goodbye, and no small talk -- ["scene:keep:ways_marta", "flagon:room", "farewell"]
  [FAIL] OL9 refused: no aim, she calls no more, and her row stays -- [{ "first": ["scene:row:who", "scene:row:bed", "farewell"], "missing": "", "scene": "wilkin_marta", "last": ["scene:keep:ways_marta", "scene:keep:wilkin_after_all", "flagon:room", "farewell"] }, "waiting", [{ "id": "scene:keep:ways_marta", "label": "Who here could teach me something?" }, { "id": "scene:keep:wilkin_after_all", "label": "I\'ll look for Wilkin after all." }]]
TEST orientation_live FAIL (2)
```

## Notes
- test_orientation_live, OL1 and OL9: the same two rows, with the same cause, as on f2cd6525 (0101_095724) and 7b067c0c (GT6, 0101_110058): SK's row `ways_marta` stands on Marta's page, and the test asks for that page word by word. The line itself holds. To decide (QUESTS or SK): whether the row should wait while his first line is open, or the test should allow it.

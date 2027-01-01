# Result 0101_090918_quests-after2_gt3 (FINAL, 09:44 UTC, by GT3)
- branch: claude/prod-quests-after @ bbfeca0cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3 has the three GT8 left open, on bbfeca0cb4: test_task_card_live and test_compass_goal GREEN; test_fix_companions red in FC3 alone, 10 of 11 green** (FC9, so long red, is green). Before he has done anything, "Talk" on Sister Maren's card should be shut with a reason ("... has seen nothing of how you go about things yet"); the hint is empty. Green on T's 0de94a1416 (GT8, 0101_042001), which has neither PEOPLE's menu nor this branch. **Red in two runs of two.** GT4 had it red on e871b9b6db too (0101_093520_quests-fc3-base), so it does not come with this branch. FINAL.
```
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
```

2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_fix_companions, test_fix_companions.again

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_compass_goal | PASS | 145 | 4.7 | 1 |
| test_fix_companions | **red** | 244 | 5.0 | 1 |
| test_fix_companions.again | **red** | 230 | 5.0 | 1 |
| test_task_card_live | PASS | 108 | 4.6 | 1 |

test_fix_companions:
```
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
```

test_fix_companions.again:
```
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
```

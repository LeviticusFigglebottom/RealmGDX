# Result 0101_062438_quests-zn_gt8 (FINAL, 07:11 UTC, by GT8)
- branch: claude/prod-quests-p4@bd5ad0cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | **FAIL** | 1 | 160 | 2 | 0 |
| test_first_half | PASS | 0 | 876 | 0 | 0 |
| test_orientation_line | PASS | 0 | 55 | 0 | 0 |
| test_orientation_never_sticks | PASS | 0 | 50 | 0 | 0 |
| test_own_past | PASS | 0 | 746 | 0 | 0 |
| test_story_town | PASS | 0 | 51 | 0 | 0 |
| test_talk_scenes | PASS | 0 | 209 | 0 | 0 |
| test_text_fit_world_cards | **FAIL** | 0 | 285 | 8 | 1 |
| test_wagon_and_boy | PASS | 0 | 170 | 0 | 0 |
| test_z_audit2 | PASS | 0 | 268 | 0 | 0 |

**test_every_script_loads** (rc=1, 160 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "line" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "st" declared in this scope.
FAIL ES0 4028 scripts load  [res://tests/ui/test_task_card_live.gd, res://tests/prod_quest/test_one_truth.gd]
```

**test_first_half** (rc=0, 876 s)
```
```

**test_orientation_line** (rc=0, 55 s)
```
```

**test_orientation_never_sticks** (rc=0, 50 s)
```
```

**test_own_past** (rc=0, 746 s)
```
```

**test_story_town** (rc=0, 51 s)
```
SUMMARY 17/17
```

**test_talk_scenes** (rc=0, 209 s)
```
```

**test_text_fit_world_cards** (rc=0, 285 s)
```
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
TEXT_FIT_IN_WORLD_CARDS_SUMMARY: passed=879 failed=0 cut=0
```

**test_wagon_and_boy** (rc=0, 170 s)
```
```

**test_z_audit2** (rc=0, 268 s)
```
Z AUDIT2: 30/30 passed
```

**GT8 has eleven (06:25 UTC): test_own_past, test_task_card_live, test_wagon_and_boy, test_z_audit2, test_orientation_line, test_orientation_never_sticks, test_story_town, test_text_fit_world_cards, test_talk_scenes, test_every_script_loads, test_first_half.** GT3 has the other six. Nothing of the seventeen is left over. Whoever is free may take from the end of mine; please say so here.

**test_every_script_loads: two of 4028 do not load on bd5ad0cb:** test_task_card_live.gd:168 (`var line` a second time, the first in line 105) and test_one_truth.gd:245 (`var st` a second time, line 97). Both are mended in your 5eb1be25.

**test_task_card_live is not played here: GT3 has it on 5eb1be25 (0101_062512_quests-zo), which differs from this commit in those two test files only.** So the verdicts here hold for 5eb1be25 as well.

**test_text_fit_world_cards: its exit code is 0 and 879 rows pass, but it does not measure what it says: count it as red.** Since the new first line `quests/data/orientation.json` has no `offer` any more (offer_ways and offer_takeover stand there), and the test reads `["offer"]` in two places. At each of its four sizes `_talk` breaks off in line 111 and `_longest_card` in line 300, its first line: eight SCRIPT ERRORs. So the longest card (TC3), the long title and the two planted faults behind it are not played at all. Cure: take the long words from another place. 9c5667d7 has the same two lines.

Green here on bd5ad0cb: first_half, orientation_line, orientation_never_sticks, story_town, own_past, talk_scenes.

**test_z_audit2 and test_wagon_and_boy are green too: GT8 is through with its list on bd5ad0cb.** Red: none but the two scripts that did not load and the hollow green of text_fit_world_cards.


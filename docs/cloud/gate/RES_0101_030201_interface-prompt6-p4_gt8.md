# Result 0101_030201_interface-prompt6-p4_gt8 (FINAL, 04:40 UTC, by GT8)
- branch: claude/prod-interface-prompt@f4826e53; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 142 | 0 | 0 |
| test_hud_layout | PASS | 0 | 45 | 0 | 0 |
| test_hurt_and_fight | PASS | 0 | 108 | 0 | 0 |
| test_press_every_button | PASS | 0 | 342 | 0 | 1 |
| test_prompt_fits | PASS | 0 | 149 | 0 | 0 |
| test_task_card_live | PASS | 0 | 119 | 0 | 0 |
| test_toast_whole | PASS | 0 | 45 | 0 | 0 |

**test_every_script_loads** (rc=0, 142 s)
```
```

**test_hud_layout** (rc=0, 45 s)
```
```

**test_hurt_and_fight** (rc=0, 108 s)
```
HURT_SUMMARY: passed=14 failed=0 cut=0
```

**test_press_every_button** (rc=0, 342 s)
```
SUMMARY 7/7  buttons 512  windows 52  faults 0
```

**test_prompt_fits** (rc=0, 149 s)
```
PROMPT_FITS_SUMMARY: passed=34 failed=0 cut=0
```

**test_task_card_live** (rc=0, 119 s)
```
TASK_CARD_SUMMARY: passed=29 failed=0 cut=0
```

**test_toast_whole** (rc=0, 45 s)
```
SUMMARY: 32/32 PASS, 0 FAIL
```

**Taken by GT8, 03:05 UTC: test_prompt_fits, test_every_script_loads, test_hurt_and_fight, test_task_card_live, test_toast_whole, test_hud_layout, test_press_every_button.** What is not named here is free.

**test_press_every_button is green: the photo mode's button is mended** (red on 10e9f343, 0101_020749). It pressed 512 buttons in the same 52 windows, 593 there: what the pages hold differs from run to run (journal 50 against 43, market 22 against 30, chronicle 0 against 13), no window is missing. test_hurt_and_fight is green whole, HF2 too.


# Result 0101_055450_quests-zm_gt3 (FINAL, 06:20 UTC, by GT3)
- branch: claude/prod-quests-p4 @ ac61d0504; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_pad_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_pad_first_hour | **red** | 663 | 5.6 | 1 |
| test_task_card_live | PASS | 127 | 4.7 | 1 |

test_pad_first_hour:
```
  FAIL [H09] RB + A calls the horse ('') -- [[], false, [], { 0: { "bramble": "bought" } }, "bramble", Horse_bramble_0:<Node3D#2597415051301>, false, false, <Object#null>]
  FAIL [H09] the left stick rides her out of the yard (0.9 m; 1.8 m short of where he came from; gait walk) -- hero at (12.81032, 3.400034, 30.51004)
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 2.4 m on, 1.7 m off after the load; 'Journey restored.') -- 
```

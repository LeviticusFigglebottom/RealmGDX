# Result 1231_231225_interface-notices1-p4_gt3 (FINAL, 23:22 UTC, by GT3)
- branch: claude/prod-interface-p4 @ cce2f2115; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**A FAULT OF THE GAME on b19345b26, not of a test: SCRIPT ERROR, again and again, in every valley** (told before the suites end, 23:21 UTC):

```
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
   at: ValleyFirstHour._hurt_hint (res://scenes/valley/valley_first_hour.gd:536)
   [1] tick (valley_first_hour.gd:527)   [2] _process (living_valley.gd:2467)
```

Line 536 came with 56c21c6b9. ValleyHUD is a CanvasLayer; that class has `visible`, not `is_visible_in_tree()` (a CanvasItem's). The effect: the hint for the badly hurt can never come, and the error is written each time the goal line's clock runs out. (My first note also said that the rest of the frame is skipped; that was wrong: only _hurt_hint itself ends, its callers go on.) test_every_script_loads cannot see it: it is found only when it runs. The other lanes' tips (quests, pointer, people-menu, cloud-z-p4, dungeons) do not have the line. **Every suite of this commit that plays in the valley will show these errors.**


**Cured on cce2f2115 (line 536 asks `h.visible` now). test_task_card_live above ran on b19345b26; test_z_first_hour and test_free_goal run on cce2f2115.**

**FINAL: the rest is superseded by 1231_232129_interface-notices2-p4 (cce2f2115), where GT3 runs test_z_first_hour, test_free_goal and test_task_card_live.**

1 pass, 0 not; SCRIPT ERROR lines 21; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_task_card_live | PASS | 135 | 4.5 | 2 |

test_task_card_live:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
```

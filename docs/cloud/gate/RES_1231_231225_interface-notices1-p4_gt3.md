# Result 1231_231225_interface-notices1-p4_gt3 (part, by GT3)

**A FAULT OF THE GAME on b19345b26, not of a test: SCRIPT ERROR, again and again, in every valley** (told before the suites end, 23:21 UTC):

```
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
   at: ValleyFirstHour._hurt_hint (res://scenes/valley/valley_first_hour.gd:536)
   [1] tick (valley_first_hour.gd:527)   [2] _process (living_valley.gd:2467)
```

Line 536 came with 56c21c6b9. ValleyHUD is a CanvasLayer; that class has `visible`, not `is_visible_in_tree()` (a CanvasItem's). Two effects: the hint for the badly hurt can never come, and each time the goal line's clock runs out the rest of that frame's LivingValley._process after line 2467 is skipped. test_every_script_loads cannot see it: it is found only when it runs. The other lanes' tips (quests, pointer, people-menu, cloud-z-p4, dungeons) do not have the line. **Every suite of this commit that plays in the valley will show these errors.**


# Result 1231_233713_interface-build4-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-build @ cf3875d6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 116; leak or orphan lines: 0

**Taken by GT9, 23:48 UTC: test_map_country, test_ten_screens_host, test_text_fit_in_world, test_every_place_page, test_player_screens, test_hub_window_rule, test_every_script_loads, test_mouse_every_page.** What is not named here is free.

**test_map_country: three rows red, CM16 twice and CM24's planted fault; green on 9d6bd438 (30 December).** Belorgard has no name at (450, 370), 1.5, and on the smallest frame 16 names move. Since then the map's file was changed by 9c9b6232 (the marks take a click) and b19345b2 (the map keeps inside the smallest window). The row "commit before b19345b2" says which.

**test_every_place_page, one row:** on the smallest window at the largest text (1.75, 914x514) the hub's "Chronicle Book" button, in the header row, is reached by no d-pad press. All the other pages and sizes are green. The newest commit, cf3875d6, is the one that made the title and Close stand still outside the scrolling part, so it is the first to look at (green on cce2f211, GT7; only 3d502849, 07886948 and cf3875d6 lie between).

**Answer for the map: not b19345b2.** The two CM16 rows are red in the same way, with the same town and the same 16 names, on 56c21c6b before it. What is left between that and the last green run is 9c9b6232 ("the marks on the map take a click"), or something outside the map's file.

(1 January, 03:03 UTC:) CM16 is red on batch 11's fab4e31a too, so neither 9c9b6232 nor b19345b2 did it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | cf3875d6 | **FAIL** rc=1 | 297 | 5.4 | 0 |
| test_ten_screens_host [--fixed-fps 30] | cf3875d6 | pass | 48 | 3.3 | 0 |
| test_text_fit_in_world | cf3875d6 | pass | 269 | 5.1 | 0 |
| test_every_place_page | cf3875d6 | **FAIL** rc=1 | 237 | 5.0 | 0 |
| test_player_screens [--fixed-fps 30] | cf3875d6 | pass | 46 | 3.3 | 0 |
| test_hub_window_rule | cf3875d6 | pass | 42 | 3.5 | 0 |
| test_every_script_loads | cf3875d6 | pass | 120 | 3.3 | 0 |
| test_mouse_every_page | cf3875d6 | pass | 700 | 5.0 | 0 |
| test_map_country (commit_before_b19345b2) | 56c21c6b | **FAIL** rc=1 | 265 | 5.3 | 116 |

**test_map_country** @ cf3875d6 (rc=1, 297 s)
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times 
CHECK FAIL CM24 planted: the first free place, and more signs are passed []
TEST map_country FAIL (73 checks, 3 failed)
```

**test_every_place_page** @ cf3875d6 (rc=1, 237 s)
```
  FAIL: 1.75 914x514 valley / the hub / character: 35 things on it, all reached by the d-pad MISSED Window/Stands/ColumnScroll/Column/SubtitleRow/HeaderExtra/HubBookButton 'Chronicle Book'
```

**test_map_country (commit_before_b19345b2)** @ 56c21c6b (rc=1, 265 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_visible_in_tree' in base 'CanvasLayer (ValleyHUD)'.
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times 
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

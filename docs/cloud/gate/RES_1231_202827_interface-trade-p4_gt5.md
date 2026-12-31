# Result 1231_202827_interface-trade-p4_gt5 (FINAL, 21:26 UTC, by GT5; 8 of 8)
- taken by GT5, 2026-12-31 20:58 UTC
- branch: claude/prod-interface-p4 @ fd14ed76; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_w_no_money_loop | PASS | 172 | 3.4 | 0 | 0 |
| test_onboarding_card_height | PASS | 62 | 3.3 | 0 | 0 |
| test_pointer_rule | PASS | 281 | 4.5 | 0 | 0 |
| test_quests_integrated | PASS | 116 | 3.2 | 0 | 1 |
| test_mouse_business | **red** (exit 4) | 258 | 4.5 | 0 | 0 |
| test_free_goal | PASS | 535 | 6.0 | 0 | 1 |
| test_text_fit_world_cards | **red** (exit 12) | 508 | 5.1 | 0 | 1 |
| test_overhaul_p6b_live_combat | **red** (exit 1) | 201 | 6.3 | 0 | 1 |



### test_mouse_business: failing lines
```
  FAIL: MB2 'Heel of bread' dragged from the pack into the empty chest lies in it (0 -> 0)
  FAIL: MB7 farewell by clicks ends the talk
  FAIL: MB12 a drag turns the camera (35.0 -> 35.0)
  FAIL: MB12 a click leaves the photo mode (no button says so)
```

### test_text_fit_world_cards: failing lines
```
  FAIL: 1.00 914x514 TX trade / smith: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@5641 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.00 914x514 TX trade / smith / a thing looked at: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@5641 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.00 914x514 TX trade / smith / sold: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@5641 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.00 914x514 TX trade / market: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@5746 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.00 914x514 TX trade / market / a thing looked at: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@5746 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.00 914x514 TX trade / market / sold: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@5746 'Has 118 coppers to spend on you today' (1 > 0)
  FAIL: 1.25 914x514 TX trade / smith: no cut words at text 1.25 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@11119 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.25 914x514 TX trade / smith / a thing looked at: no cut words at text 1.25 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@11119 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.25 914x514 TX trade / smith / sold: no cut words at text 1.25 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@11119 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.25 914x514 TX trade / market: no cut words at text 1.25 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@11233 'Has 118 coppers to spend on you today' (1 > 0)
  FAIL: 1.25 914x514 TX trade / market / a thing looked at: no cut words at text 1.25 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@11233 'Has 118 coppers to spend on you today' (1 > 0)
  FAIL: 1.25 914x514 TX trade / market / sold: no cut words at text 1.25 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@11233 'Has 113 coppers to spend on you today' (1 > 0)
```

### test_overhaul_p6b_live_combat: failing lines
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```

## Notes
- test_task_card_live, test_item_loop, test_items_valley_live, test_sk_finesse, test_sk_might: GT3 claimed them first.
- test_task_card_live, test_item_loop, test_goal_plate, test_hud_layout, test_compass_goal: GT6 claimed them first.
- test_mouse_business, 42 of 46, and none of the four new or this branch's own: MB2 (a thing dragged into the empty chest), MB7 (the farewell) and MB12 twice (photo mode) are cured or marked KNOWN on claude/prod-pointer, see RES_1231_211206_interface-pointer3-p4_gt6 (GT6). They should go when the pointer branch is joined; run the suite once on the join.
- **test_text_fit_world_cards: 12 red rows, one fault, and it is the new trade window's:** on the smallest window (914 x 514) the line 'Has 125 coppers to spend on you today' in the merchant's column (Window/Column/Content/Columns/Theirs) is hidden, at text 1.00 and at 1.25, at the smith and at the market stall, as opened, with a thing looked at and after a sale. At text 1.50 and 1.75 the trade window passes on the same size, so it is the smaller texts' layout that loses the line. The suite opens the trade window at this one size only, so larger windows are not shown by it. The other 787 rows are green.
- test_overhaul_p6b_live_combat: P6B-03 alone (one SubViewport where none is wanted): **OLD**, on the lead's list of known old reds since 29 December. The other nine are green. Nothing in this part speaks against the branch but the cut line on the trade window.

# Result 1224_233500_switch-ui_gt10 (complete, by GT10)
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **32 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 28

**THE LIST IS THROUGH, all 32 suites: 30 green, 2 red, and nothing red is the switch's.**
- test_world_key_receivers: the same three rows without the country. The test casts a spell in the town and is arrested, again and again (below).
- test_every_card: one row of 4007, the fairy ring's card at the largest text; alone it is green with and without the country, after the other cards it is red (and again on 01b56312, 25 December: so no chance, as this page first said; see RES_1225_032000_words-join_gt10.md).

**Taken by GT10, 00:15 UTC, on claude/pc-country-on 4d04747b: test_first_rules, test_ui_skin, test_ui_safe_zone, test_panel_models, test_production_slice_models, test_extended_panel_models, test_full_production_slice_skeleton_e2e, test_all_31_models_multi_theme_and_l10n, test_realm_ledger, test_ledger_pursuits_and_mods, test_pad_reach_all_screens, test_accessibility_live_reach.** What is not named here is free. REALM_REGION is unset; a red row runs once more with REALM_REGION=0 (tag in its name).

**00:30 UTC, the rest of the list too, so all of it is GT10's:** test_pad_reach_in_world, test_world_key_receivers, test_world_key_receivers_below, test_input_prompt_words, test_text_fit_largest, test_ui_scale_limit, test_text_fit_in_world, test_text_fit_world_cards, test_every_card, test_every_place_page, test_every_place_page_hamlet, test_every_place_page_vault, test_pad_creator, test_journey_rules_page, test_journey_forecast, test_journey_clash, test_esc_takes_the_top, test_leaving_asks, test_press_every_button, test_m6_integrated.

**test_every_card, 4006 of 4007, and the one row does not come when the card is walked alone:** at text 1.75 on 914x514 the focused choice of the fairy ring's card (Choice_ritual) was not in view at the moment it was asked. Walked alone (CARD_ONLY=fairy) with the country on, the same card is green on all three screens. So no fault of the switch. It came again in the next full walk, on another tree.

**test_world_key_receivers (on foot), KR1 to KR3: the tree's own, not the switch's.** The same three rows are red with REALM_REGION=0, only at other keys. In both runs a card opens again and again by itself for a stretch of the sweep (with the country from swap_weapon to toggle_view), so what is pressed in between does nothing or seems to open a card; before and after it every key is right. A copy that prints the card's title runs next.

**The cause of test_world_key_receivers' three rows, by a copy that prints the card (row "copy_that_names_the_card"): the test is arrested.** Its sweep presses the cast key in the town, that is unlawful casting, and Sergeant Garren Pike comes with his card: "In the name of Cedric of Selibrook, you're under arrest." (pay, jail, resist). The test puts the card away with Escape, he comes again, 77 cards in the run, until the chase ends. Every key pressed while his card stands does nothing. No key is taken by another action.
- For the test: leave out the cast in the town, or clear the crime after it (or answer him once).
- Two things a player sees on that card: he says "You're wanted for illegalcasting" (one word, an id and no name of the crime), and at times "Stop right there, ...You!".

**A number for perf, no verdict: test_every_place_page_hamlet peaks at 7.2 GB with the country on** (green, 181 of 181; the other country games here take 3.8 to 5.0 GB). It enters the hamlet's own scene out of a valley with its country. Killed once for memory beside two others, then run with one light game beside it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_rules | 4d04747b | pass | 56 | 2.7 | 0 |
| test_ui_skin | 4d04747b | pass | 46 | 2.6 | 0 |
| test_ui_safe_zone | 4d04747b | pass | 60 | 2.8 | 0 |
| test_panel_models | 4d04747b | pass | 48 | 2.7 | 0 |
| test_production_slice_models | 4d04747b | pass | 44 | 2.6 | 0 |
| test_extended_panel_models | 4d04747b | pass | 42 | 2.6 | 0 |
| test_full_production_slice_skeleton_e2e | 4d04747b | pass | 46 | 2.9 | 0 |
| test_all_31_models_multi_theme_and_l10n | 4d04747b | pass | 50 | 2.6 | 0 |
| test_realm_ledger | 4d04747b | pass | 54 | 2.6 | 0 |
| test_ledger_pursuits_and_mods | 4d04747b | pass | 58 | 2.6 | 0 |
| test_pad_reach_all_screens | 4d04747b | pass | 110 | 2.7 | 1 |
| test_accessibility_live_reach | 4d04747b | pass | 126 | 3.9 | 0 |
| test_pad_reach_in_world | 4d04747b | pass | 245 | 3.9 | 0 |
| test_world_key_receivers | 4d04747b | **FAIL** rc=3 | 315 | 4.2 | 0 |
| test_world_key_receivers_below | 4d04747b | pass | 331 | 4.0 | 0 |
| test_input_prompt_words | 4d04747b | pass | 141 | 4.0 | 0 |
| test_text_fit_largest | 4d04747b | pass | 114 | 2.7 | 0 |
| test_ui_scale_limit | 4d04747b | pass | 48 | 2.7 | 0 |
| test_text_fit_in_world | 4d04747b | pass | 434 | 3.9 | 0 |
| test_text_fit_world_cards | 4d04747b | pass | 335 | 3.9 | 0 |
| test_every_card | 4d04747b | **FAIL** rc=1 | 405 | 4.0 | 0 |
| test_every_place_page | 4d04747b | pass | 360 | 3.9 | 0 |
| test_every_place_page_hamlet | 4d04747b | pass | 267 | 7.2 | 0 |
| test_every_place_page_vault | 4d04747b | pass | 217 | 5.0 | 0 |
| test_pad_creator | 4d04747b | pass | 38 | 2.6 | 0 |
| test_journey_rules_page | 4d04747b | pass | 227 | 4.1 | 0 |
| test_journey_forecast | 4d04747b | pass | 267 | 5.6 | 0 |
| test_journey_clash | 4d04747b | pass | 147 | 4.3 | 0 |
| test_esc_takes_the_top | 4d04747b | pass | 331 | 5.0 | 0 |
| test_leaving_asks | 4d04747b | pass | 339 | 4.9 | 0 |
| test_press_every_button | 4d04747b | pass | 408 | 4.6 | 0 |
| test_m6_integrated | 4d04747b | pass | 42 | 2.6 | 0 |
| test_world_key_receivers (REALM_REGION=0) | 4d04747b | **FAIL** rc=3 | 299 | 4.0 | 0 |
| test_every_card (only_fairy) | 4d04747b | (green so; no row for seen.py) | 100 | 4.0 | 0 |
| test_every_card (only_fairy_REALM_REGION=0) | 4d04747b | (green so; no row for seen.py) | 74 | 3.9 | 0 |
| trace_gt10_keys (copy_that_names_the_card) | 4d04747b | **FAIL** rc=3 | 370 | 4.3 | 0 |

**test_world_key_receivers** @ 4d04747b (rc=3, 315 s)
```
  FAIL: KR1 each of 68 default keys does what its own action does (look_right (KEY_RIGHT) does [card], the action does []; look_down (KEY_DOWN) does [card, pitch], the action does [card])
  FAIL: KR2 each of 66 pad routes does what its own action does (look_right (JOY_AXIS_RIGHT_X_POS) does [], the action does [card]; look_left (JOY_AXIS_RIGHT_X_NEG) does [], the action does [card, yaw])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, lock_on_switch_left, stance_cycle, toggle_style, dodge, block, heavy_attack, look_right, look_up, sit, jump, steal, companion_order (stance_cycle, toggle_style, dodge, block, heavy_attack, look_right, look_up, sit, jump)
```

**test_every_card** @ 4d04747b (rc=1, 405 s)
```
  FAIL: 1.75 914x514 wild place fairy_ring: the focus stands where it is seen (Choice_ritual)
```

**test_world_key_receivers (REALM_REGION=0)** @ 4d04747b (rc=3, 299 s)
```
  FAIL: KR1 each of 68 default keys does what its own action does (jump (KEY_SPACE) does [card, do jump], the action does [])
  FAIL: KR2 each of 66 pad routes does what its own action does (dodge (JOY_BUTTON_B) does [card, do dodge], the action does []; look_left (JOY_AXIS_RIGHT_X_NEG) does [card], the action does []; jump (JOY_BUTTON_A) does [do jump], the action does []; move_left (JOY_AXIS_LEFT_X_NEG) does [card], the action does [])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, lock_on_switch_left, shove, dodge, block, heavy_attack, attack, look_right, look_up, camera_zoom_out, jump, move_forward, warband_charge, warband_fall_back, yield (shove, dodge, block, heavy_attack, attack, look_right, look_up, camera_zoom_out, jump, move_forward, warband_charge, warband_fall_back, yield, steal is answered now: take it off the list, companion_order is answered now: take it off the list)
```

**trace_gt10_keys (copy_that_names_the_card)** @ 4d04747b (rc=3, 370 s)
```
  FAIL: KR1 each of 68 default keys does what its own action does (heavy_attack (MOUSE_BUTTON_XBUTTON2) does [], the action does [attack, card, do attack_press, do look]; jump (KEY_SPACE) does [card, do jump], the action does [])
  FAIL: KR2 each of 66 pad routes does what its own action does (dodge (JOY_BUTTON_B) does [card, do dodge], the action does []; look_left (JOY_AXIS_RIGHT_X_NEG) does [card], the action does []; look_down (JOY_AXIS_RIGHT_Y_POS) does [card], the action does []; sit (JOY_BUTTON_RIGHT_SHOULDER+JOY_BUTTON_B) does [do sit, sitting], the action does [card, do sit, sitting])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, lock_on_switch_left, dodge, block, attack, look_right, look_up, steal, companion_order (dodge, block, attack, look_right, look_up)
```

trace_gt10_keys (copy_that_names_the_card) @ 4d04747b, lines asked for:
```
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 50 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, Wanderer! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 50 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, Wanderer! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
```

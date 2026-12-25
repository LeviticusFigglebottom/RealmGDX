# Result 1224_233500_switch-ui_gt10 (part, 14 to come, by GT10)
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **18 pass, 4 red, 14 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 16

**Taken by GT10, 00:15 UTC, on claude/pc-country-on 4d04747b: test_first_rules, test_ui_skin, test_ui_safe_zone, test_panel_models, test_production_slice_models, test_extended_panel_models, test_full_production_slice_skeleton_e2e, test_all_31_models_multi_theme_and_l10n, test_realm_ledger, test_ledger_pursuits_and_mods, test_pad_reach_all_screens, test_accessibility_live_reach.** What is not named here is free. REALM_REGION is unset; a red row runs once more with REALM_REGION=0 (tag in its name).

**00:30 UTC, the rest of the list too, so all of it is GT10's:** test_pad_reach_in_world, test_world_key_receivers, test_world_key_receivers_below, test_input_prompt_words, test_text_fit_largest, test_ui_scale_limit, test_text_fit_in_world, test_text_fit_world_cards, test_every_card, test_every_place_page, test_every_place_page_hamlet, test_every_place_page_vault, test_pad_creator, test_journey_rules_page, test_journey_forecast, test_journey_clash, test_esc_takes_the_top, test_leaving_asks, test_press_every_button, test_m6_integrated.

**test_every_card, 4006 of 4007, and the one row does not come again:** at text 1.75 on 914x514 the focused choice of the fairy ring's card (Choice_ritual) was not in view at the moment it was asked. Walked alone (CARD_ONLY=fairy) with the country on, the same card is green on all three screens. So no fault of the switch; most likely the page had not scrolled yet on a full box.

**test_world_key_receivers (on foot), KR1 to KR3: the tree's own, not the switch's.** The same three rows are red with REALM_REGION=0, only at other keys. In both runs a card opens again and again by itself for a stretch of the sweep (with the country from swap_weapon to toggle_view), so what is pressed in between does nothing or seems to open a card; before and after it every key is right. A copy that prints the card's title runs next.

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
| test_accessibility_live_reach | 4d04747b | pass | 126 | 3.9 | 0 |
| test_world_key_receivers | 4d04747b | **FAIL** rc=3 | 315 | 4.2 | 0 |
| test_ui_scale_limit | 4d04747b | pass | 48 | 2.7 | 0 |
| test_every_card | 4d04747b | **FAIL** rc=1 | 405 | 4.0 | 0 |
| test_pad_creator | 4d04747b | pass | 38 | 2.6 | 0 |
| test_journey_clash | 4d04747b | pass | 147 | 4.3 | 0 |
| test_leaving_asks | 4d04747b | pass | 339 | 4.9 | 0 |
| test_m6_integrated | 4d04747b | pass | 42 | 2.6 | 0 |
| test_world_key_receivers (REALM_REGION=0) | 4d04747b | **FAIL** rc=3 | 299 | 4.0 | 0 |
| test_every_card (only_fairy) | 4d04747b | pass | 100 | 4.0 | 0 |
| test_every_card (only_fairy_REALM_REGION=0) | 4d04747b | pass | 74 | 3.9 | 0 |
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
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: ? |  | [] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 50 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, Wanderer! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 50 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, Wanderer! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Come quietly. Or don't. I've not hit anyone all week. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | Pay the fine of 120 coppers, or come with me to the cells. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: Sergeant Garren Pike | Stop right there, ...You! You're wanted for illegalcasting. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Sergeant Garren Pike | In the name of Cedric of Selibrook, you're under arrest. | ["arrest:pay", "arrest:jail", "arrest:resist"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
TRACE card: Pass the time | You find somewhere to sit and let the time go by. Waiting is not sleeping: you will be as tired and hungry as the hours  | ["wait_hour", "wait_dusk", "leave"] prompt '<null>'
TRACE card: (gone) prompt '<null>'
```

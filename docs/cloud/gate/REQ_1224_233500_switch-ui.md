# Request 1224_233500_switch-ui
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: 4d04747b0 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_first_rules test_ui_skin test_ui_safe_zone test_panel_models test_production_slice_models test_extended_panel_models test_full_production_slice_skeleton_e2e test_all_31_models_multi_theme_and_l10n test_realm_ledger test_ledger_pursuits_and_mods test_pad_reach_all_screens test_accessibility_live_reach test_pad_reach_in_world test_world_key_receivers test_world_key_receivers_below test_input_prompt_words test_text_fit_largest test_ui_scale_limit test_text_fit_in_world test_text_fit_world_cards test_every_card test_every_place_page test_every_place_page_hamlet test_every_place_page_vault test_pad_creator test_journey_rules_page test_journey_forecast test_journey_clash test_esc_takes_the_top test_leaving_asks test_press_every_button test_m6_integrated
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.

# RES 1224_233500_switch-valley_gt7
- **FINAL**, GT7, 2026-12-25 21:16 UTC. claude/pc-country-on 4d04747b0 since 00:06 UTC, claude/cloud-t-switch d7bfed25c before (T, INBOX; every row says its commit), REALM_REGION unset (the open country ON). **Taken by GT7, 00:20 UTC the last of them: test_w_craft_live, test_prop_collision, test_drop_words, test_review_loot_rebuild, test_review_spell_refusal_text, test_review_props_travel, test_review_spells_rebuild, test_we_sight_journey, test_m12_hub_world_ripples_e2e, test_valley_polish.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **8 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 9 suites.

- `test_prop_collision`: red with REALM_REGION=0 too, the same four rows: the tree's, not the switch's (hunters_trailhead and wildlife_tracking_blind do not open).
- `test_valley_polish` INPUT: the same red with REALM_REGION=0 (that run was killed for memory after it had printed the row): the tree's, not the switch's. It reads E_shift 0->0, E_grain 0->0: the grain is not taken.

## Red
- `test_prop_collision` [4d04747b] rc 4, 113 s, 0 SCRIPT ERROR, peak 3633 MB, 1 beside at start
    - [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
    - [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
    - [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
    - [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): RED too (rc 4): [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18 // [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead // [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind // [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17 111 s
- `test_valley_polish` [4d04747b] rc 1, 339 s, 0 SCRIPT ERROR, peak 4139 MB, 2 beside at start
    - [FAIL] INPUT :: zero_raw_key_inputmap_action_routing_verified — player_keys_open_nothing=true dev_f8_opens=true f8_closes=true book=true esc=true ctrl_f1_hints=true dev_f2_only_burns=true E_shift=0->0 E_grain=0->0
    - VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
    - the same sha with REALM_REGION=0 (green there = it is the switch, red there = it is the tree): RED too (rc -9): [FAIL] INPUT :: zero_raw_key_inputmap_action_routing_verified — player_keys_open_nothing=true dev_f8_opens=true f8_closes=true book=true esc=true ctrl_f1_hints=true dev_f2_only_burns=true E_shift=0->0 172 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_w_craft_live | 4d04747b0 | pass | 240 | 4.1 | yes |
| test_drop_words | 4d04747b0 | pass | 143 | 3.7 | yes |
| test_review_loot_rebuild | 4d04747b0 | pass | 50 | 2.8 | yes |
| test_review_spell_refusal_text | 4d04747b0 | pass | 50 | 2.8 | 0 |
| test_review_props_travel | 4d04747b0 | pass | 107 | 3.8 | yes |
| test_review_spells_rebuild | 4d04747b0 | pass | 93 | 3.7 | yes |
| test_we_sight_journey | 4d04747b0 | pass | 224 | 3.9 | yes |
| test_m12_hub_world_ripples_e2e | 4d04747b0 | pass | 58 | 2.8 | yes |

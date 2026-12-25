# RES 1225_001114_country-map_gt7
- **in work, 7 to go**, GT7, 2026-12-25 03:25 UTC. claude/prod-ui-country-map e72fd72ed. **Taken by GT7, 03:18 UTC: test_controls_remap_page, test_controls_remap_journey, test_hud_layout, test_player_screens, test_player_words, test_told_spell_keys, test_playable_wave4_wiring, test_ui_safe_zone, test_text_fit_largest, test_pad_reach_all_screens, test_l10n_runtime_leak_audit.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_controls_remap_page | e72fd72ed | pass | 97 | 2.6 | 0 |
| test_hud_layout | e72fd72ed | pass | 40 | 2.5 | 0 |
| test_player_screens | e72fd72ed | pass | 48 | 2.6 | 0 |
| test_controls_remap_journey | e72fd72ed | pass | 125 | 3.9 | yes |

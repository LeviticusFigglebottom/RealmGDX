# RES 1225_001114_country-map_gt7
- **FINAL**, GT7, 2026-12-25 20:44 UTC. claude/prod-ui-country-map e72fd72ed. **Taken by GT7, 03:18 UTC: test_controls_remap_page, test_controls_remap_journey, test_hud_layout, test_player_screens, test_player_words, test_told_spell_keys, test_playable_wave4_wiring, test_ui_safe_zone, test_text_fit_largest, test_pad_reach_all_screens, test_l10n_runtime_leak_audit.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **10 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 4 suites.

- `test_player_words` PW1: one thin page of 926: `bestiary:storm_eel`, its "Carries" has no text. It is the bestiary's (an entry of the storm eel without loot words), not the map's; no row of a tree without this branch was run.

## Red
- `test_player_words` rc 1, 129 s, 0 SCRIPT ERROR, peak 3688 MB, 2 beside at start
    - [FAIL] [PW1] every page of the codex in plain words -- 926 entries, 12 about the program left out, 0 words, 1 thin

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_controls_remap_page | e72fd72ed | pass | 97 | 2.6 | 0 |
| test_hud_layout | e72fd72ed | pass | 40 | 2.5 | 0 |
| test_player_screens | e72fd72ed | pass | 48 | 2.6 | 0 |
| test_controls_remap_journey | e72fd72ed | pass | 125 | 3.9 | yes |
| test_ui_safe_zone | e72fd72ed | pass | 69 | 2.9 | 0 |
| test_playable_wave4_wiring | e72fd72ed | pass | 109 | 3.7 | yes |
| test_told_spell_keys | e72fd72ed | pass | 177 | 4.1 | yes |
| test_text_fit_largest | e72fd72ed | pass | 97 | 2.6 | 0 |
| test_l10n_runtime_leak_audit | e72fd72ed | pass | 50 | 2.5 | 0 |
| test_pad_reach_all_screens | e72fd72ed | pass | 117 | 2.6 | 0 |

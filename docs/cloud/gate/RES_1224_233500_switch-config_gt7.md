# RES 1224_233500_switch-config_gt7
- **FINAL**, GT7, 2026-12-25 21:42 UTC. claude/pc-country-on 4d04747b0 since 00:06 UTC, claude/cloud-t-switch d7bfed25c before (T, INBOX; every row says its commit), REALM_REGION unset (the open country ON). **Taken by GT7, 01:26 UTC the last of them: test_preset_rules_by_rule, test_config_seed_worlds, test_config_live_phase_b_reach, test_config_live_wave6_reach, test_config_live_wave7b_gameplay_rules, test_config_live_wave8a_magic_history, test_config_live_wave9_society_factions, test_config_live_wave12_rng_salts, test_world_living_politics, test_world_living_economy.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **10 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 5 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_preset_rules_by_rule | 4d04747b0 | pass | 113 | 2.7 | 0 |
| test_config_seed_worlds | 4d04747b0 | pass | 58 | 2.5 | 0 |
| test_config_live_phase_b_reach | 4d04747b0 | pass | 44 | 2.5 | 0 |
| test_config_live_wave6_reach | 4d04747b0 | pass | 54 | 2.5 | yes |
| test_config_live_wave7b_gameplay_rules | 4d04747b0 | pass | 46 | 2.5 | yes |
| test_config_live_wave8a_magic_history | 4d04747b0 | pass | 58 | 2.8 | yes |
| test_config_live_wave9_society_factions | 4d04747b0 | pass | 44 | 2.5 | yes |
| test_config_live_wave12_rng_salts | 4d04747b0 | pass | 56 | 2.8 | yes |
| test_world_living_politics | 4d04747b0 | pass | 54 | 2.6 | 0 |
| test_world_living_economy | 4d04747b0 | pass | 61 | 2.6 | 0 |

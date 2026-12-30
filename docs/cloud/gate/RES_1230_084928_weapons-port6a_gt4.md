# Result 1230_084928_weapons-port6a_gt4 (part, 08:54 UTC, 10 to come)
- branch: claude/prod-weapons-port-1229; run on a5859c32; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_vault_warden | - | PASS | 143 | 4.7 | 0 | - | a5859c32 |

To come: test_every_script_loads, test_vault_warden_answers, test_vault_fight, test_foe_temper, test_combat_brains, test_place_fight, test_net_flask, test_shut_door, test_site_break, test_tree_felling

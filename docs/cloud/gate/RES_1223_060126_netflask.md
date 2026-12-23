# Result 1223_060126_netflask (part, 06:11 UTC)
- branch: claude/prod-weapons-netflask @ 8a2fef9f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)



| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_combat_profiles | PASS | 2 | 0.2 |  |
| test_overhaul_p6a_weapons | PASS | 2 | 0.3 |  |
| test_throwing | PASS | 88 | 2.9 |  |
| test_ws8b_ranged_spells | PASS | 49 | 2.3 |  |

To come: test_thrown_each

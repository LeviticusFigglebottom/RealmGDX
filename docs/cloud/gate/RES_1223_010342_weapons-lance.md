# Result 1223_010342_weapons-lance (part, 01:06 UTC)
- branch: claude/prod-weapons-saddle-alone @ 6886c5cc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- The suites that name "knockdown": test_combat_sys, test_combat_rules, test_anim_events (and test_valley_saddle itself).

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_projectile_aim | PASS | 10 | 0.3 |  |

To come: PLANTED test_valley_saddle, test_anim_events, test_combat_rules, test_combat_sys, test_horse_ride, test_valley_saddle run 1, test_valley_saddle run 2

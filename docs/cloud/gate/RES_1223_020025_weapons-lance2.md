# Result 1223_020025_weapons-lance2 (part, 04:52 UTC)
- branch: claude/prod-weapons-saddle-alone @ b9208294; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- Suites: those that name "knockdown" or read the rig styles (grep over all test_*.gd for RigStyle, rig_style, styles/, default.tres, knockdown).

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_anim_events | PASS | 6 | 0.3 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_combat_sys | PASS | 2 | 0.2 |  |
| test_enemy_telegraph | PASS | 4 | 0.3 |  |
| test_person_foe | PASS | 12 | 0.3 |  |
| test_rig | PASS | 127 | 0.3 |  |

To come: test_cover, test_figure_bones, test_m_warband_live, test_said_gestures, test_skirts, test_soles, test_step_room, test_swing_contact, test_valley_saddle, test_valley_saddle_2, test_valley_saddle_plant=no_throw, test_walk_smooth, test_windup_pose_face, test_worn_tools
